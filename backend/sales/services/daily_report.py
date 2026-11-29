from decimal import Decimal

import copy

from inventory.models import Inventory
from inventory.stock_services import (
    daily_usage_by_inventory,
    expiry_status,
    forecast_usage,
    recommend_order,
    stock_status,
)

from datetime import timedelta

from django.utils import timezone

from sales.models import ForecastRun, ForecastValue
from sales.services import queries
from sales.services.daily_insights import build_daily_insights
from review.models import Review
from weatherdata.models import (
    WeatherCollectionRun,
    WeatherDatum,
    WeatherLocation,
    WeatherForecastPublication,
)


def _money(value):
    return int(value or 0)


def _comparison(current, previous):
    current = _money(current)
    previous = _money(previous)

    change = current - previous
    percent = (
        round(change / previous * 100, 1)
        if previous else None
    )

    return {
        "amount": change,
        "percent": percent,
    }


def _weather_for_date(store, target_date):
    """과거는 관측값, 오늘과 미래는 최신 단기예보를 조회한다."""
    location = WeatherLocation.objects.filter(store=store).first()

    if not location:
        return {
            "status": "UNAVAILABLE",
            "date": target_date.isoformat(),
            "items": {},
        }

    if target_date <= timezone.localdate():
        runs = WeatherCollectionRun.objects.filter(
            source_type="observed",
            dataset_type="asos_daily",
            location=location,
            status__in=("succeeded", "partial"),
        ).order_by("-collected_at", "-pk")

        for run in runs:
            rows = WeatherDatum.objects.filter(
                collection_run=run,
                valid_at__date=target_date,
                period="daily",
                data_layer="raw",
                quality_status__in=("valid", "estimated"),
            )

            items = {
                row.variable: (
                    float(row.value_numeric)
                    if row.value_numeric is not None
                    else row.value_text
                )
                for row in rows
            }

            if items:
                return {
                    "status": "AVAILABLE",
                    "date": target_date.isoformat(),
                    "type": "OBSERVED",
                    "items": items,
                }

        return {
            "status": "UNAVAILABLE",
            "date": target_date.isoformat(),
            "items": {},
        }

    publications = WeatherForecastPublication.objects.filter(
        location=location,
        dataset_type="short_forecast",
    ).order_by("-issued_at", "-pk")

    for publication in publications:
        run = publication.collection_runs.filter(
            status__in=("succeeded", "partial"),
        ).order_by("-collected_at", "-pk").first()

        if not run:
            continue

        rows = WeatherDatum.objects.filter(
            forecast_publication=publication,
            collection_run=run,
            valid_at__date=target_date,
            period="hourly",
            data_layer="raw",
            quality_status__in=("valid", "estimated"),
        ).order_by("valid_at")

        grouped = {}

        for row in rows:
            value = (
                float(row.value_numeric)
                if row.value_numeric is not None
                else row.value_text
            )

            grouped.setdefault(row.variable, []).append({
                "time": timezone.localtime(
                    row.valid_at
                ).strftime("%H:%M"),
                "value": value,
                "unit": row.unit,
            })

        if grouped:
            return {
                "status": "AVAILABLE",
                "date": target_date.isoformat(),
                "type": "FORECAST",
                "issued_at": timezone.localtime(
                    publication.issued_at
                ).isoformat(),
                "items": grouped,
            }

    return {
        "status": "UNAVAILABLE",
        "date": target_date.isoformat(),
        "items": {},
    }


def _tomorrow_forecast(store, target_date):
    run = ForecastRun.objects.filter(
        store=store,
        status=ForecastRun.Status.COMPLETED,
        values__target_date=target_date,
    ).order_by("-generated_at", "-pk").distinct().first()

    if not run:
        return {
            "status": "UNAVAILABLE",
            "sales": None,
            "menus": [],
        }

    rows = ForecastValue.objects.filter(
        run=run,
        target_date=target_date,
    ).select_related("menu")

    sales_row = rows.filter(
        series_key="daily:sales",
        granularity=ForecastValue.Granularity.DAILY,
        metric=ForecastValue.Metric.SALES,
    ).first()

    menu_rows = rows.filter(
        granularity=ForecastValue.Granularity.MENU,
        metric=ForecastValue.Metric.QUANTITY,
        menu__isnull=False,
    ).order_by("-predicted_value")

    menu_summary = {}

    for row in menu_rows:
        menu_id = row.menu_id

        if menu_id not in menu_summary:
            menu_summary[menu_id] = {
                "menu_id": menu_id,
                "menu_name": row.menu.name,
                "quantity": 0.0,
                "hot_quantity": 0.0,
                "ice_quantity": 0.0,
                "other_quantity": 0.0,
            }

        quantity = float(row.predicted_value)
        menu_summary[menu_id]["quantity"] += quantity

        if row.serving_temperature == "HOT":
            menu_summary[menu_id]["hot_quantity"] += quantity
        elif row.serving_temperature == "ICE":
            menu_summary[menu_id]["ice_quantity"] += quantity
        else:
            menu_summary[menu_id]["other_quantity"] += quantity

    menus = sorted(
        menu_summary.values(),
        key=lambda item: item["quantity"],
        reverse=True,
    )

    for menu in menus:
        for key in (
            "quantity",
            "hot_quantity",
            "ice_quantity",
            "other_quantity",
        ):
            menu[key] = round(menu[key], 2)

    return {
        "status": "AVAILABLE",
        "run_id": run.pk,
        "generated_at": timezone.localtime(
            run.generated_at
        ).isoformat(),
        "sales": (
            float(sales_row.predicted_value)
            if sales_row else None
        ),
        "menus": menus,
    }

def _inventory_summary(store):
    """현재 재고 상태와 기존 발주 추천 로직을 이용한 요약."""
    as_of = timezone.localdate()

    usage_map = daily_usage_by_inventory(
        store,
        today=as_of,
        window=14,
    )
    series_map = forecast_usage(store)

    inventories = Inventory.objects.filter(
        store=store,
    ).select_related("ingredient").order_by("ingredient_name")

    items = []

    for inv in inventories:
        per_day = usage_map.get(inv.pk, Decimal("0")) or Decimal("0")

        exp_days, exp_state = expiry_status(
            inv.expiration_date,
            as_of,
        )

        # 유통기한 경과 재고는 실제 사용 가능한 재고에서 제외
        available_quantity = (
            Decimal("0")
            if exp_state == "expired"
            else inv.quantity
        )

        if exp_state == "expired":
            days_left = 0.0 if per_day > 0 else None
            status = "expired"
        else:
            days_left, status = stock_status(
                available_quantity,
                per_day,
            )

        order_inv = copy.copy(inv)

        if exp_state == "expired":
            order_inv.quantity = Decimal("0")
            order_inv.expiration_date = None

        order_qty, order_note = recommend_order(
            order_inv,
            per_day,
            target_days=7,
            today=as_of,
            series=(series_map or {}).get(inv.pk),
        )

        if exp_state == "expired":
            order_note = "유통기한 경과 재고 제외. " + order_note

        items.append({
            "inventory_id": inv.pk,
            "ingredient_name": inv.ingredient_name,
            "quantity": float(inv.quantity),
            "unit": inv.unit,
            "daily_usage": round(float(per_day), 2),
            "days_left": (
                round(days_left, 1)
                if days_left is not None else None
            ),
            "stock_status": status,
            "expiration_date": (
                inv.expiration_date.isoformat()
                if inv.expiration_date else None
            ),
            "expiration_days_left": exp_days,
            "expiration_status": exp_state,
            "recommended_order_qty": float(order_qty),
            "order_note": order_note,
        })

    return {
        "status": "AVAILABLE" if items else "NO_DATA",
        "as_of": as_of.isoformat(),
        "basis": (
            "판매량 예측 합산"
            if series_map else "최근 14일 판매량 평균"
        ),
        "target_days": 7,
        "summary": {
            "total": len(items),
            "danger": sum(
                1 for item in items
                if item["stock_status"] == "danger"
            ),
            "low": sum(
                1 for item in items
                if item["stock_status"] == "low"
            ),
            "expiring": sum(
                1 for item in items
                if item["expiration_status"] == "expiring"
            ),
            "expired": sum(
                1 for item in items
                if item["expiration_status"] == "expired"
            ),
            "recommended_order_count": sum(
                1 for item in items
                if item["recommended_order_qty"] > 0
            ),
        },
        "items": items,
    }

def build_daily_report(store, target_date):
    """선택한 날짜의 운영 결과와 다음 날 준비 정보를 구성한다."""
    tomorrow = target_date + timedelta(days=1)
    previous_week = target_date - timedelta(days=7)

    daily = queries.daily_totals(
        store, target_date, target_date
    )
    today = daily.get(target_date, {})

    previous_daily = queries.daily_totals(
        store, previous_week, previous_week
    )
    previous = previous_daily.get(previous_week, {})

        # 당일과 전주 같은 요일의 매출 데이터를 함께 전달
    insight_daily = {
        **previous_daily,
        **daily,
    }

    operations = build_daily_insights(
        store,
        target_date,
        insight_daily,
    )

    sales = _money(today.get("sales"))
    orders = int(today.get("orders", 0))
    average_ticket = round(sales / orders) if orders else None

    hourly = queries.hourly_totals(
        store, target_date, target_date
    )

    hourly_rows = [
    {
        "hour": hour,
        "sales": _money(hourly.get(hour, {}).get("sales", 0)),
        "orders": int(hourly.get(hour, {}).get("orders", 0)),
    }
    for hour in range(8, 22)
]

    active_hours = [
        row for row in hourly_rows if row["sales"] > 0
    ]

    peak_hour = (
        max(active_hours, key=lambda row: row["sales"])
        if active_hours else None
    )
    low_hour = (
        min(active_hours, key=lambda row: row["sales"])
        if active_hours else None
    )

    menu_rows = queries.menu_sales_summary(
        store, target_date, target_date
    )

    total_menu_revenue = sum(
        row["revenue"] for row in menu_rows
    )

    menus = [
        {
            **row,
            "revenue_share": (
                round(row["revenue"] / total_menu_revenue * 100, 1)
                if total_menu_revenue else 0
            ),
        }
        for row in menu_rows
    ]

    review_rows = Review.objects.filter(
        store=store,
        reviewed_at__date=target_date,
    )

    sentiment = {
        "positive": review_rows.filter(
            sentiment="positive"
        ).count(),
        "negative": review_rows.filter(
            sentiment="negative"
        ).count(),
        "neutral": review_rows.filter(
            sentiment="neutral"
        ).count(),
    }

    review_count = review_rows.count()

    review_comments = list(
        review_rows.exclude(content="")
        .order_by("-reviewed_at")
        .values("content", "sentiment")[:5]
    )

    return {
        "store_id": store.pk,
        "report_date": target_date.isoformat(),
        "report_title": "오늘의 운영 리포트",
        "sales": {
            "amount": sales if today else None,
            "orders": orders if today else None,
            "average_ticket": average_ticket,
            "previous_week_same_day": (
                _money(previous.get("sales"))
                if previous else None
            ),
            "comparison": (
                _comparison(sales, previous.get("sales"))
                if today and previous else None
            ),
            "status": "AVAILABLE" if today else "NO_DATA",
        },
        "hourly_sales": hourly_rows,
        "sales_flow": {
            "peak_hour": peak_hour,
            "low_hour": low_hour,
            "status": "AVAILABLE" if active_hours else "NO_DATA",
        },
        "menus": menus,
        "menu_analysis": {
            "top_selling": menus[:3],
            "low_selling": menus[-3:],
            "total_menu_revenue": total_menu_revenue,
            "status": "AVAILABLE" if menus else "NO_DATA",
        },
        "reviews": {
            "count": review_count,
            "sentiment": sentiment,
            "comments": review_comments,
            "status": "AVAILABLE" if review_count else "NO_DATA",
        },
        "operations": operations,
        "inventory": _inventory_summary(store),
        "weather": _weather_for_date(store, target_date),
        "tomorrow": {
            "date": tomorrow.isoformat(),
            "weather": _weather_for_date(store, tomorrow),
            "forecast": _tomorrow_forecast(store, tomorrow),
        },
    }
