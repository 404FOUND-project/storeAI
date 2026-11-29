
from datetime import timedelta

from django.utils import timezone

from sales.models import ForecastRun, ForecastValue
from sales.services import queries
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

    if target_date < timezone.localdate():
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

    sales = _money(today.get("sales"))
    orders = int(today.get("orders", 0))
    average_ticket = round(sales / orders) if orders else None

    hourly = queries.hourly_totals(
        store, target_date, target_date
    )

    hourly_rows = [
        {
            "hour": hour,
            "sales": _money(value.get("sales")),
            "orders": int(value.get("orders", 0)),
        }
        for hour, value in sorted(hourly.items())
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
        "weather": _weather_for_date(store, target_date),
        "tomorrow": {
            "date": tomorrow.isoformat(),
            "weather": _weather_for_date(store, tomorrow),
            "forecast": _tomorrow_forecast(store, tomorrow),
        },
    }
