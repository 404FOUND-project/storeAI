from collections import defaultdict
from datetime import date, datetime, time

from django.db.models import Count, F, Sum
from django.db.models.functions import ExtractHour
from django.utils import timezone

from sales.models import Sales, SalesItem


def _aware_bounds(start, end):
    return (
        timezone.make_aware(datetime.combine(start, time.min)),
        timezone.make_aware(datetime.combine(end, time.min)),
    )


def build_annual_report(store, year):
    start = date(year, 1, 1)
    end = date(year + 1, 1, 1)
    lower, upper = _aware_bounds(start, end)

    # 일별 매출 및 주문 집계
    daily_rows = (
        Sales.objects.filter(
            store=store,
            sold_at__gte=lower,
            sold_at__lt=upper,
        )
        .annotate(day=timezone.localdate if False else F("sold_at__date"))
        .values("day")
        .annotate(
            sales=Sum("total_amount"),
            orders=Count("id"),
        )
        .order_by("day")
    )

    daily = {}
    for row in daily_rows:
        day = row["day"]
        if isinstance(day, datetime):
            day = timezone.localtime(day).date()
        daily[day] = {
            "sales": int(row["sales"] or 0),
            "orders": int(row["orders"] or 0),
        }

    total_sales = sum(row["sales"] for row in daily.values())
    order_count = sum(row["orders"] for row in daily.values())
    recorded_days = len(daily)

    # 월별 실적
    monthly_totals = {
        month: {"month": month, "sales": 0, "orders": 0, "recorded_days": 0}
        for month in range(1, 13)
    }
    for day, row in daily.items():
        item = monthly_totals[day.month]
        item["sales"] += row["sales"]
        item["orders"] += row["orders"]
        item["recorded_days"] += 1

    monthly = list(monthly_totals.values())

    # 메뉴별 판매 수량 및 매출
    menu_rows = (
        SalesItem.objects.filter(
            sales__store=store,
            sales__sold_at__gte=lower,
            sales__sold_at__lt=upper,
        )
        .values("menu_id", "menu__name")
        .annotate(
            total_quantity=Sum("quantity"),
            revenue=Sum(F("quantity") * F("unit_price")),
        )
    )

    menus = [
        {
            "menu_id": row["menu_id"],
            "menu_name": row["menu__name"] or "삭제된 메뉴",
            "quantity": int(row["total_quantity"] or 0),
            "revenue": int(row["revenue"] or 0),
        }
        for row in menu_rows
    ]

    top_quantity = sorted(
        menus, key=lambda item: item["quantity"], reverse=True
    )[:5]
    top_revenue = sorted(
        menus, key=lambda item: item["revenue"], reverse=True
    )[:5]

    # 요일별 평균: 매출 기록이 있는 해당 요일만 분모에 포함
    weekday_names = [
        "월요일", "화요일", "수요일", "목요일",
        "금요일", "토요일", "일요일",
    ]
    weekday_totals = {
        index: {"sales": 0, "orders": 0, "recorded_days": 0}
        for index in range(7)
    }

    for day, row in daily.items():
        item = weekday_totals[day.weekday()]
        item["sales"] += row["sales"]
        item["orders"] += row["orders"]
        item["recorded_days"] += 1

    weekday = []
    for index, item in weekday_totals.items():
        days = item["recorded_days"]
        weekday.append({
            "weekday": weekday_names[index],
            "total_sales": item["sales"],
            "total_orders": item["orders"],
            "recorded_days": days,
            "avg_daily_sales": round(item["sales"] / days) if days else None,
            "avg_daily_orders": round(item["orders"] / days, 1) if days else None,
        })

    # 시간대별 평균: 해당 시간대의 매출 합계 / 연간 매출 기록 일수
    hourly_rows = (
        Sales.objects.filter(
            store=store,
            sold_at__gte=lower,
            sold_at__lt=upper,
        )
        .annotate(hour=ExtractHour("sold_at"))
        .values("hour")
        .annotate(
            sales=Sum("total_amount"),
            orders=Count("id"),
        )
        .order_by("hour")
    )
    hourly_totals = {
        row["hour"]: {
            "sales": int(row["sales"] or 0),
            "orders": int(row["orders"] or 0),
        }
        for row in hourly_rows
    }

    hourly = [
        {
            "hour": hour,
            "total_sales": hourly_totals.get(hour, {}).get("sales", 0),
            "total_orders": hourly_totals.get(hour, {}).get("orders", 0),
            "avg_daily_sales": (
                round(hourly_totals.get(hour, {}).get("sales", 0) / recorded_days)
                if recorded_days else None
            ),
        }
        for hour in range(24)
    ]

    # 확인된 수치만으로 인사이트 생성
    insights = []
    active_months = [item for item in monthly if item["recorded_days"] > 0]

    if active_months:
        best_month = max(active_months, key=lambda item: item["sales"])
        lowest_month = min(active_months, key=lambda item: item["sales"])
        insights.append({
            "type": "FACT",
            "title": "월별 매출 성과",
            "detail": (
                f'{best_month["month"]}월 매출이 '
                f'{best_month["sales"]:,}원으로 가장 높았고, '
                f'{lowest_month["month"]}월은 '
                f'{lowest_month["sales"]:,}원으로 가장 낮았습니다.'
            ),
        })

    if top_quantity:
        item = top_quantity[0]
        insights.append({
            "type": "FACT",
            "title": "가장 많이 판매된 메뉴",
            "detail": (
                f'{item["menu_name"]}이(가) '
                f'{item["quantity"]:,}개 판매되어 수량 기준 1위를 기록했습니다.'
            ),
        })

    active_weekdays = [item for item in weekday if item["recorded_days"] > 0]
    if active_weekdays:
        peak_weekday = max(
            active_weekdays,
            key=lambda item: item["avg_daily_sales"],
        )
        insights.append({
            "type": "FACT",
            "title": "요일별 매출 특징",
            "detail": (
                f'{peak_weekday["weekday"]}의 평균 일매출이 '
                f'{peak_weekday["avg_daily_sales"]:,}원으로 가장 높았습니다.'
            ),
        })

    active_hours = [item for item in hourly if item["total_sales"] > 0]
    if active_hours:
        peak_hour = max(active_hours, key=lambda item: item["avg_daily_sales"])
        insights.append({
            "type": "FACT",
            "title": "시간대별 매출 특징",
            "detail": (
                f'{peak_hour["hour"]}시의 일평균 매출이 '
                f'{peak_hour["avg_daily_sales"]:,}원으로 가장 높았습니다.'
            ),
        })

    return {
        "store_id": store.pk,
        "store_name": store.name,
        "year": year,
        "period_start": start.isoformat(),
        "period_end": date(year, 12, 31).isoformat(),
        "summary": {
            "total_sales": total_sales,
            "order_count": order_count,
            "average_ticket": round(total_sales / order_count) if order_count else None,
            "recorded_sales_days": recorded_days,
        },
        "monthly": monthly,
        "menus": {
            "top_quantity": top_quantity,
            "top_revenue": top_revenue,
        },
        "patterns": {
            "weekday": weekday,
            "hourly": hourly,
        },
        "insights": insights,
        "status": "AVAILABLE" if recorded_days else "NO_DATA",
        "notice": (
            "매출 기록이 있는 날짜를 기준으로 평균을 계산했습니다. "
            "기록이 없는 날짜를 휴무일 또는 0원 매출로 간주하지 않습니다."
        ),
    }
