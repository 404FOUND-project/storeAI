from datetime import timedelta

from django.utils import timezone

from sales.services.monthly_report import (
    sales_daily,
    menu_summary,
    patterns,
    review_summary,
    calendar_summary,
    aware_bounds,
)


def week_bounds(target_date=None):
    """
    가장 최근에 완료된 월요일~일요일 주간을 반환한다.
    반환값: (조회 시작일, 조회 종료일, 다음 날)
    """
    target_date = target_date or timezone.localdate()

    # 이번 주 월요일
    this_monday = target_date - timedelta(days=target_date.weekday())

    # 직전 완료 주간
    end = this_monday
    start = end - timedelta(days=7)

    return start, end


def build_weekly_report(store, target_date=None):
    start, end = week_bounds(target_date)

    previous_start = start - timedelta(days=7)
    previous_end = start

    actuals = sales_daily(store, start, end)
    previous = sales_daily(store, previous_start, previous_end)

    total_sales = sum(row["sales"] for row in actuals.values())
    order_count = sum(row["orders"] for row in actuals.values())

    previous_sales = sum(row["sales"] for row in previous.values())
    previous_orders = sum(row["orders"] for row in previous.values())

    def change(current, old):
        return round((current - old) / old * 100, 1) if old else None

        # 요일별 매출을 월요일부터 일요일 순서로 정렬
    weekly_patterns = patterns(store, start, end)

    weekday_order = {
        "월요일": 0,
        "화요일": 1,
        "수요일": 2,
        "목요일": 3,
        "금요일": 4,
        "토요일": 5,
        "일요일": 6,
    }

    weekly_patterns["weekday"].sort(
        key=lambda item: weekday_order.get(item["weekday"], 7)
    )

       # 해당 주간 종료일까지의 누적 리뷰 평점
    from review.models import Review
    from django.db.models import Avg, Count

    _, review_upper = aware_bounds(start, end)

    cumulative_reviews = Review.objects.filter(
        store=store,
        source="DUMMY",
        reviewed_at__isnull=False,
        reviewed_at__lt=review_upper,
    )

    cumulative_stats = cumulative_reviews.aggregate(
        count=Count("id"),
        average=Avg("rating"),
    )

    # 해당 주간 신규 리뷰
    reviews = review_summary(store, start, end)
    reviews.pop("notice", None)

    reviews["weekly_review_count"] = reviews["review_count"]
    reviews["cumulative_review_count"] = cumulative_stats["count"]
    reviews["cumulative_average_rating"] = (
        round(float(cumulative_stats["average"]), 1)
        if cumulative_stats["average"] is not None
        else None
    )

    return {
        "store_id": store.id,
        "store_name": store.name,
        "period_start": start.isoformat(),
        "period_end": (end - timedelta(days=1)).isoformat(),
        "sales": {
            "total_sales": total_sales,
            "order_count": order_count,
            "average_ticket": round(total_sales / order_count)
            if order_count else None,
            "recorded_sales_days": len(actuals),
            "previous_week_sales": previous_sales,
            "previous_week_order_count": previous_orders,
            "sales_change_amount": total_sales - previous_sales,
            "order_change_amount": order_count - previous_orders,
            "sales_change_percent": change(total_sales, previous_sales),
            "order_change_percent": change(order_count, previous_orders),
            "daily": [
                {"date": day.isoformat(), **row}
                for day, row in sorted(actuals.items())
            ],
        },
        "menus": menu_summary(store, start, end),
        "patterns": weekly_patterns,
        "reviews": reviews,
        "calendar": calendar_summary(store, start, end, actuals),
    }