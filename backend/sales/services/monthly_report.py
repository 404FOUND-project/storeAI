import csv
from collections import Counter, defaultdict
from datetime import date, datetime, time, timedelta
from pathlib import Path

from django.db.models import Avg, Count, F, Sum
from django.db.models.functions import ExtractHour, ExtractWeekDay, TruncDate
from django.utils import timezone

from sales.models import Sales, SalesItem, ForecastValue
from review.models import Review


def month_bounds(year, month):
    start = date(year, month, 1)
    end = date(year + (month == 12), 1 if month == 12 else month + 1, 1)
    return start, end


def aware_bounds(start, end):
    return (
        timezone.make_aware(datetime.combine(start, time.min)),
        timezone.make_aware(datetime.combine(end, time.min)),
    )


def sales_daily(store, start, end):
    lower, upper = aware_bounds(start, end)
    rows = (
        Sales.objects.filter(store=store, sold_at__gte=lower, sold_at__lt=upper)
        .annotate(day=TruncDate("sold_at"))
        .values("day")
        .annotate(sales=Sum("total_amount"), orders=Count("id"))
        .order_by("day")
    )
    return {
        row["day"]: {
            "sales": int(row["sales"] or 0),
            "orders": int(row["orders"] or 0),
        }
        for row in rows
    }


def menu_summary(store, start, end):
    lower, upper = aware_bounds(start, end)
    rows = list(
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
        .order_by("-revenue")
    )
    total = sum(int(row["revenue"] or 0) for row in rows)
    items = [
        {
            "menu_id": row["menu_id"],
            "menu_name": row["menu__name"] or "삭제된 메뉴",
            "quantity": int(row["total_quantity"] or 0),
            "revenue": int(row["revenue"] or 0),
            "share_percent": round(int(row["revenue"] or 0) / total * 100, 1) if total else None,
        }
        for row in rows
    ]
    return {
        "items": items,
        "top": items[:5],
        "low": sorted(items, key=lambda item: item["revenue"])[:5],
        "total_item_revenue": total,
    }


def patterns(store, start, end):
    lower, upper = aware_bounds(start, end)
    qs = Sales.objects.filter(store=store, sold_at__gte=lower, sold_at__lt=upper)
    weekday_names = {
        1: "일요일", 2: "월요일", 3: "화요일", 4: "수요일",
        5: "목요일", 6: "금요일", 7: "토요일",
    }
    weekdays = (
        qs.annotate(day=ExtractWeekDay("sold_at"))
        .values("day")
        .annotate(sales=Sum("total_amount"), orders=Count("id"))
        .order_by("day")
    )
    hours = (
        qs.annotate(hour=ExtractHour("sold_at"))
        .values("hour")
        .annotate(sales=Sum("total_amount"), orders=Count("id"))
        .order_by("hour")
    )
    return {
        "weekday": [
            {"weekday": weekday_names.get(r["day"], "기타"),
             "sales": int(r["sales"] or 0), "orders": r["orders"]}
            for r in weekdays
        ],
        "hourly": [
            {"hour": r["hour"], "sales": int(r["sales"] or 0), "orders": r["orders"]}
            for r in hours
        ],
    }


def forecast_summary(store, start, end, actuals):
    rows = (
        ForecastValue.objects.filter(
            run__store=store,
            run__status="COMPLETED",
            granularity="DAILY",
            metric="SALES",
            target_date__gte=start,
            target_date__lt=end,
            run__as_of__lt=F("target_date"),
        )
        .values("target_date", "predicted_value", "run_id", "run__generated_at")
        .order_by("target_date", "-run__generated_at")
    )
    selected = {}
    for row in rows:
        selected.setdefault(row["target_date"], row)

    items = []
    for day, row in selected.items():
        if day not in actuals:
            continue
        predicted = float(row["predicted_value"])
        actual = actuals[day]["sales"]
        items.append({
            "date": day.isoformat(),
            "predicted_sales": round(predicted, 1),
            "actual_sales": actual,
            "absolute_error": round(abs(predicted - actual), 1),
            "run_id": row["run_id"],
        })

    if not items:
        return {
            "status": "NO_DATA", "sample_count": 0, "items": [],
            "message": "해당 월에 비교 가능한 저장 예측이 없습니다. 새 예측은 실행하지 않았습니다.",
        }

    error = sum(item["absolute_error"] for item in items)
    actual_total = sum(item["actual_sales"] for item in items)
    return {
        "status": "AVAILABLE",
        "sample_count": len(items),
        "mae": round(error / len(items), 1),
        "wape_percent": round(error / actual_total * 100, 1) if actual_total else None,
        "items": items,
    }


def review_summary(store, start, end):
    lower, upper = aware_bounds(start, end)
    qs = Review.objects.filter(
        store=store, source="DUMMY",
        reviewed_at__gte=lower, reviewed_at__lt=upper,
    )
    stats = qs.aggregate(count=Count("id"), average=Avg("rating"))
    sentiments = {
        row["sentiment"]: row["count"]
        for row in qs.values("sentiment").annotate(count=Count("id"))
    }
    categories = [
        {"category": row["category"], "count": row["count"]}
        for row in qs.exclude(category="").values("category")
        .annotate(count=Count("id")).order_by("-count")
    ]
    keywords = Counter()
    for value in qs.values_list("keywords", flat=True):
        if isinstance(value, list):
            keywords.update(str(v).strip() for v in value if str(v).strip())

    return {
        "status": "AVAILABLE" if stats["count"] else "NO_DATA",
        "review_count": stats["count"],
        "average_rating": round(float(stats["average"]), 1) if stats["average"] is not None else None,
        "sentiment_counts": sentiments,
        "category_counts": categories,
        "top_keywords": [
            {"keyword": key, "count": count}
            for key, count in keywords.most_common(10)
        ],
        "notice": "월간 리뷰 분석 결과입니다.",
    }


def weather_summary(store, start, end, actuals):
    try:
        from weatherdata.models import WeatherDatum
    except ImportError:
        return {"status": "NO_DATA"}

    lower, upper = aware_bounds(start, end)
    rows = WeatherDatum.objects.filter(
        collection_run__location__store=store,
        collection_run__source_type="observed",
        collection_run__dataset_type="asos_daily",
        collection_run__status="succeeded",
        valid_at__gte=lower,
        valid_at__lt=upper,
        quality_status="valid",
        value_numeric__isnull=False,
    ).values("valid_at", "variable", "value_numeric")

    daily = defaultdict(dict)
    values = defaultdict(list)

    for row in rows:
        day = timezone.localtime(row["valid_at"]).date()
        variable = row["variable"]
        value = float(row["value_numeric"])
        daily[day][variable] = value
        values[variable].append(value)

    menu_rows = SalesItem.objects.filter(
        sales__store=store,
        sales__sold_at__gte=lower,
        sales__sold_at__lt=upper,
    ).annotate(
        day=TruncDate("sales__sold_at")
    ).values(
        "day", "menu__name", "menu__category", "serving_temperature"
    ).annotate(quantity=Sum("quantity"))

    menu_daily = defaultdict(list)
    for row in menu_rows:
        menu_daily[row["day"]].append(row)

    def compare_days(days):
        days = [d for d in days if d in actuals]
        if not days:
            return {"status": "NO_DATA", "sample_days": 0}

        quantities = defaultdict(int)
        temperatures = defaultdict(int)
        categories = defaultdict(int)
        sales_total = 0
        orders_total = 0

        for day in days:
            sales_total += actuals[day]["sales"]
            orders_total += actuals[day]["orders"]
            for item in menu_daily.get(day, []):
                name = item["menu__name"]
                qty = item["quantity"] or 0
                quantities[name] += qty
                categories[item["menu__category"] or "미분류"] += qty
                temp = item["serving_temperature"]
                if temp in ("HOT", "ICE"):
                    temperatures[temp] += qty

        known_temp = sum(temperatures.values())
        return {
            "status": "AVAILABLE",
            "sample_days": len(days),
            "avg_daily_sales": round(sales_total / len(days)),
            "avg_daily_orders": round(orders_total / len(days), 1),
            "avg_daily_quantity": round(sum(quantities.values()) / len(days), 1),
            "top_menus": [
                {
                    "name": name,
                    "quantity": qty,
                    "avg_daily_quantity": round(qty / len(days), 1),
                }
                for name, qty in sorted(
                    quantities.items(),
                    key=lambda x: x[1] / len(days),
                    reverse=True
                )[:5]
            ],
            "category_quantity": dict(categories),
            "temperature_quantity": dict(temperatures),
            "temperature_ratio": {
                key: round(value / known_temp * 100, 1)
                for key, value in temperatures.items()
            } if known_temp else {},
        }

    temperature_days = [
        (day, data["avg_temperature"])
        for day, data in daily.items()
        if "avg_temperature" in data and day in actuals
    ]
    temperature_comparison = {"status": "INSUFFICIENT_DATA"}
    if len(temperature_days) >= 6:
        ordered = sorted(value for _, value in temperature_days)
        median = ordered[len(ordered) // 2]
        high = [day for day, value in temperature_days if value >= median]
        low = [day for day, value in temperature_days if value < median]
        temperature_comparison = {
            "threshold_celsius": median,
            "high_temperature": compare_days(high),
            "low_temperature": compare_days(low),
            "method": "관측 평균기온 중앙값 기준",
        }

    rain_days = [
        (day, data["precipitation"])
        for day, data in daily.items()
        if "precipitation" in data and day in actuals
    ]
    rain_comparison = {"status": "INSUFFICIENT_DATA"}
    if len(rain_days) >= 4:
        rainy = [day for day, value in rain_days if value > 0]
        dry = [day for day, value in rain_days if value == 0]
        rain_comparison = {
            "rainy": compare_days(rainy),
            "non_rainy": compare_days(dry),
            "measured_days": len(rain_days),
            "method": "강수량이 기록된 날짜만 비교",
        }

    averages = {
        key: round(sum(nums) / len(nums), 2)
        for key, nums in values.items() if nums
    }

    return {
        "status": "AVAILABLE" if daily else "NO_DATA",
        "observed_daily_averages": averages,
        "temperature_comparison": temperature_comparison,
        "rain_comparison": rain_comparison,
        "matched_days": len(set(daily) & set(actuals)),
        "notice": "관측 데이터만 사용하며, 날씨와 판매량의 관계가 인과관계를 의미하지는 않습니다. HOT/ICE 미분류 판매는 온도 비중에서 제외합니다.",
    }

def csv_rows(path):
    if not path.exists():
        return []
    with path.open("r", encoding="utf-8-sig", newline="") as file:
        return list(csv.DictReader(file))



def calendar_summary(store, start, end, actuals):
    root = Path(__file__).resolve().parents[3]
    holiday_files = [
        root / "data" / "holidays" / "404dabang_holidays.csv",
        root / "data" / "holidays" / "404dabang_holidays_2026-11_2027-12.csv",
    ]
    academic_file = root / "docs" / "source" / "school_academic_calendar.csv"

    next_start = end
    next_end = month_bounds(
        end.year,
        end.month
    )[1]

    holidays_by_date = {}
    all_holidays = []
    for file_path in holiday_files:
        for row in csv_rows(file_path):
            raw = row.get("locdate") or row.get("date") or ""
            try:
                day = (
                    date.fromisoformat(raw[:10])
                    if "-" in raw
                    else datetime.strptime(raw, "%Y%m%d").date()
                )
            except ValueError:
                continue

            if row.get("isHoliday", "").lower() not in ("true", "1", "y"):
                continue

            item = {
                "date": day.isoformat(),
                "name": row.get("dateName", ""),
                "classification": row.get("holiday_classification", ""),
            }
            all_holidays.append((day, item))
            if start <= day < end:
                holidays_by_date[(day, item["name"])] = item

    academic = []
    all_academic = []
    for row in csv_rows(academic_file):
        try:
            event_start = date.fromisoformat(row.get("start_date", "")[:10])
            event_end = date.fromisoformat(row.get("end_date", "")[:10])
        except ValueError:
            continue

        if row.get("verified_status") not in ("verified", "user_confirmed"):
            continue
        item = {
            "date": event_start.isoformat(),
            "end_date": event_end.isoformat(),
            "school": row.get("school_name", ""),
            "event_type": row.get("event_type", ""),
            "event_name": row.get("event_name", ""),
        }
        all_academic.append((event_start, event_end, item))
        if event_end >= start and event_start < end:
            academic.append(item)

    special_days = set()
    holiday_days = set()
    for day, _ in all_holidays:
        if start <= day < end:
            holiday_days.add(day)
            special_days.add(day)

    academic_type_days = defaultdict(set)
    for event_start, event_end, item in all_academic:
        first = max(start, event_start)
        last = min(end - timedelta(days=1), event_end)
        if first <= last:
            day = first
            while day <= last:
                academic_type_days[item["event_type"]].add(day)
                special_days.add(day)
                day += timedelta(days=1)

    lower, upper = aware_bounds(start, end)
    item_rows = SalesItem.objects.filter(
        sales__store=store,
        sales__sold_at__gte=lower,
        sales__sold_at__lt=upper,
    ).annotate(
        day=TruncDate("sales__sold_at")
    ).values("day", "menu__name").annotate(quantity=Sum("quantity"))

    menu_by_day = defaultdict(list)
    for row in item_rows:
        menu_by_day[row["day"]].append(row)

    def compare(event_days):
        event_days = sorted(day for day in event_days if day in actuals)
        baseline_days = sorted(
            day for day in actuals
            if day not in special_days
            and any(day.weekday() == event_day.weekday() for event_day in event_days)
        )

        if len(event_days) < 2 or len(baseline_days) < 2:
            return {
                "status": "INSUFFICIENT_DATA",
                "event_days": len(event_days),
                "comparison_days": len(baseline_days),
            }

        def summarize(days):
            sales_total = sum(actuals[day]["sales"] for day in days)
            orders_total = sum(actuals[day]["orders"] for day in days)
            quantities = defaultdict(int)
            for day in days:
                for row in menu_by_day.get(day, []):
                    quantities[row["menu__name"]] += row["quantity"] or 0
            return {
                "sample_days": len(days),
                "avg_daily_sales": round(sales_total / len(days)),
                "avg_daily_orders": round(orders_total / len(days), 1),
                "avg_daily_quantity": round(sum(quantities.values()) / len(days), 1),
                "top_menus": [
                    {
                        "name": name,
                        "quantity": qty,
                        "avg_daily_quantity": round(qty / len(days), 1),
                    }
                    for name, qty in sorted(
                        quantities.items(),
                        key=lambda x: x[1] / len(days),
                        reverse=True
                    )[:5]
                ],
            }

        event = summarize(event_days)
        baseline = summarize(baseline_days)
        old = baseline["avg_daily_sales"]
        event["sales_change_percent"] = (
            round((event["avg_daily_sales"] - old) / old * 100, 1)
            if old else None
        )
        return {
            "status": "AVAILABLE",
            "event": event,
            "same_weekday_normal": baseline,
            "comparison_rule": "같은 요일의 일반 날짜와 비교",
        }

    academic_comparisons = {
        event_type: compare(days)
        for event_type, days in academic_type_days.items()
    }

    holiday_comparison = compare(holiday_days)

    upcoming_holidays = [
        item for day, item in all_holidays
        if next_start <= day < next_end
    ]
    upcoming_academic = [
        item for event_start, event_end, item in all_academic
        if event_end >= next_start and event_start < next_end
    ]

    # 다음 달 일정과 이번 달 동일 유형의 실제 판매 결과 연결
    operating_recommendations = []

    def recommendation_data(event, comparison, event_type, event_name, school=""):
        menus = event.get("top_menus", [])
        if not menus:
            return None

        menu_text = ", ".join(
            f'{item["name"]} {item.get("avg_daily_quantity", 0):.1f}개/일'
            for item in menus[:3]
        )

        return {
            "event_type": event_type,
            "event_name": event_name,
            "school": school,
            "sample_days": event.get("sample_days", 0),
            "avg_daily_sales": event.get("avg_daily_sales"),
            "sales_change_percent": event.get("sales_change_percent"),
            "top_menus": menus[:5],
            "recommendation": (
                f'과거 유사 일정에서 {menu_text} 순으로 판매됐습니다. '
                '해당 메뉴의 원재료와 재고를 우선 점검하세요.'
            ),
            "basis": "이번 달 동일 유형 일정의 실제 판매 기록",
        }

    for item in upcoming_academic:
        event_type = item.get("event_type")
        # 시험·방학만 판매 패턴 기반 운영 제안 대상으로 사용
        if event_type not in ("exam", "vacation"):
            continue

        comparison = academic_comparisons.get(event_type, {})
        if comparison.get("status") != "AVAILABLE":
            continue

        event = comparison.get("event", {})
        recommendation = recommendation_data(
            event,
            comparison,
            event_type,
            item.get("event_name", ""),
            item.get("school", ""),
        )
        if recommendation:
            event_start = date.fromisoformat(item["date"])
            event_end = date.fromisoformat(item["end_date"])
            recommendation["period_start"] = max(
                event_start, next_start
            ).isoformat()
            recommendation["period_end"] = min(
                event_end, next_end - timedelta(days=1)
            ).isoformat()
            recommendation["sample_days"] = event.get("sample_days", 0)
            operating_recommendations.append(recommendation)

    # 다음 달 공휴일이 실제로 있을 때만 공휴일 판매 패턴 연결
    if upcoming_holidays and holiday_comparison.get("status") == "AVAILABLE":
        holiday_event = holiday_comparison.get("event", {})
        recommendation = recommendation_data(
            holiday_event,
            holiday_comparison,
            "holiday",
            "공휴일",
        )
        if recommendation:
            recommendation["period_start"] = min(
                item["date"] for item in upcoming_holidays
            )
            recommendation["period_end"] = max(
                item["date"] for item in upcoming_holidays
            )
            operating_recommendations.append(recommendation)

    return {
        "holidays": sorted(holidays_by_date.values(), key=lambda x: x["date"]),
        "academic_calendar": sorted(
            academic, key=lambda x: (x["date"], x["school"])
        ),
        "academic_comparisons": academic_comparisons,
        "holiday_comparison": holiday_comparison,
        "upcoming_next_month": {
            "period_start": next_start.isoformat(),
            "period_end": (next_end - timedelta(days=1)).isoformat(),
            "holidays": upcoming_holidays,
            "academic_calendar": upcoming_academic,
        },
        "operating_recommendations": operating_recommendations,
        "notice": "검증된 일정만 사용합니다. 매출 비교는 같은 요일의 일반 날짜를 기준으로 하며, 표본이 부족하면 비교하지 않습니다.",
    }

def build_monthly_report(store, year, month):
    start, end = month_bounds(year, month)
    previous_start = (start - timedelta(days=1)).replace(day=1)
    actuals = sales_daily(store, start, end)
    previous = sales_daily(store, previous_start, start)

    total = sum(row["sales"] for row in actuals.values())
    orders = sum(row["orders"] for row in actuals.values())
    previous_total = sum(row["sales"] for row in previous.values())
    previous_orders = sum(row["orders"] for row in previous.values())

    def change(current, old):
        return round((current - old) / old * 100, 1) if old else None

    sales = {
        "total_sales": total,
        "order_count": orders,
        "average_ticket": round(total / orders) if orders else None,
        "recorded_sales_days": len(actuals),
        "previous_month_sales": previous_total,
        "previous_month_order_count": previous_orders,
        "sales_change_percent": change(total, previous_total),
        "order_change_percent": change(orders, previous_orders),
        "daily": [
            {"date": day.isoformat(), **row}
            for day, row in sorted(actuals.items())
        ],
        "patterns": patterns(store, start, end),
        "notice": "매출 기록이 없는 날짜는 휴무일 또는 0원 매출로 간주하지 않습니다.",
    }

    menus = menu_summary(store, start, end)
    forecast = forecast_summary(store, start, end, actuals)
    reviews = review_summary(store, start, end)
    weather = weather_summary(store, start, end, actuals)
    calendar = calendar_summary(store, start, end, actuals)

    insights = []

    # 잘한 점: 전월 대비 매출과 주문 변화
    sales_change = sales.get("sales_change_percent")
    order_change = sales.get("order_change_percent")

    if sales_change is not None and order_change is not None:
        sales_word = "증가" if sales_change >= 0 else "감소"
        order_word = "증가" if order_change >= 0 else "감소"

        insights.append({
            "type": "FACT",
            "title": "잘한 점",
            "detail": (
                f'전월 대비 매출이 {abs(sales_change):.1f}% {sales_word}했고, '
                f'주문 수는 {abs(order_change):.1f}% {order_word}했습니다. '
                f'이번 달 총매출은 {sales["total_sales"]:,}원, '
                f'주문 수는 {sales["order_count"]:,}건입니다.'
            ),
        })
    else:
        insights.append({
            "type": "FACT",
            "title": "이번 달 실적",
            "detail": (
                f'총매출 {sales["total_sales"]:,}원, '
                f'주문 수 {sales["order_count"]:,}건을 기록했습니다.'
            ),
        })

    # 개선할 점: 리뷰 및 판매 하위 메뉴 분석
    improvement_parts = []

    if reviews.get("status") == "AVAILABLE":
        sentiment = reviews.get("sentiment_counts", {})
        negative_count = sentiment.get("negative", 0)
        rating = reviews.get("average_rating")
        categories = reviews.get("category_counts", [])

        category_labels = {
            "TASTE": "맛",
            "PRICE": "가격",
            "AMOUNT": "양",
            "SERVICE": "서비스",
            "ETC": "기타",
        }

        category_text = ", ".join(
            f'{category_labels.get(row["category"], row["category"])} {row["count"]}건'
            for row in categories[:3]
        )

        review_text = (
            f'리뷰 {reviews["review_count"]}건 중 '
            f'부정 의견은 {negative_count}건'
        )

        if rating is not None:
            review_text += f', 평균 평점은 {rating:.1f}점'

        review_text += "입니다."

        if category_text:
            review_text += (
                f' 리뷰 분류에서는 {category_text} 순으로 많이 나타났습니다.'
            )

        review_text += " 해당 항목의 고객 의견을 우선 확인해 보세요."
        improvement_parts.append(review_text)

    low_menus = menus.get("low", [])

    if low_menus:
        low_text = ", ".join(
            f'{item["menu_name"]} ({item["quantity"]}개)'
            for item in low_menus[:3]
        )

        improvement_parts.append(
            f'판매 하위 메뉴는 {low_text}입니다. '
            '판매 추이를 더 살펴보고 메뉴 구성이나 노출 방식을 점검해 보세요.'
        )

    if improvement_parts:
        insights.append({
            "type": "ACTION",
            "title": "개선할 점",
            "detail": " ".join(improvement_parts),
        })

    # 기온별 인기 메뉴
    temp = weather.get("temperature_comparison", {})
    high = temp.get("high_temperature", {})
    low = temp.get("low_temperature", {})

    if high.get("status") == "AVAILABLE" and low.get("status") == "AVAILABLE":

        def menu_text(group):
            rows = group.get("top_menus", [])

            return ", ".join(
                f'{item["name"]} {item.get("avg_daily_quantity", 0):.1f}개/일'
                for item in rows[:3]
            ) or "판매 메뉴 데이터 부족"

        insights.append({
            "type": "FACT",
            "title": "기온별 판매 특징",
            "detail": (
                f'고온일에는 {menu_text(high)}, '
                f'저온일에는 {menu_text(low)}의 일평균 판매량이 높았습니다. '
                f'(고온일 {high["sample_days"]}일, '
                f'저온일 {low["sample_days"]}일 기준)'
            ),
        })

    # 다음 달 운영 전략: 여러 일정을 하나로 통합
    recommendations = calendar.get("operating_recommendations", [])

    if recommendations:
        grouped = {}

        for row in recommendations:
            menu_key = tuple(
                (item.get("name"), item.get("avg_daily_quantity"))
                for item in row.get("top_menus", [])[:3]
            )

            key = (
                row.get("event_type"),
                row.get("sample_days"),
                menu_key,
            )

            group = grouped.setdefault(key, {
                "events": [],
                "sample_days": row.get("sample_days", 0),
                "menus": row.get("top_menus", [])[:3],
            })

            school = row.get("school", "")
            event_name = row.get("event_name", "")
            start_date = str(row.get("period_start", ""))[:10]
            end_date = str(row.get("period_end", ""))[:10]

            date_text = start_date

            if end_date and end_date != start_date:
                date_text += f'~{end_date}'

            event_text = " ".join(
                value for value in [school, event_name] if value
            )

            if date_text:
                event_text += f' ({date_text})'

            group["events"].append(event_text)

        strategy_parts = []

        for group in grouped.values():
            event_text = ", ".join(group["events"])

            menu_text_value = ", ".join(
                f'{item["name"]} {item.get("avg_daily_quantity", 0):.1f}개/일'
                for item in group["menus"]
            )

            if menu_text_value:
                strategy_parts.append(
                    f'{event_text}: 과거 유사 일정 {group["sample_days"]}일 동안 '
                    f'{menu_text_value} 순으로 판매됐습니다.'
                )

        if strategy_parts:
            insights.append({
                "type": "ACTION",
                "title": "다음 달 운영 전략",
                "detail": (
                    " ".join(strategy_parts)
                    + " 해당 메뉴의 원재료와 재고를 미리 점검하세요. "
                    "과거 판매 기록을 바탕으로 한 참고 제안이며 "
                    "미래 판매량을 확정하는 예측은 아닙니다."
                ),
            })

    return {
        "store_id": store.id,
        "store_name": store.name,
        "year": year,
        "month": month,
        "period_start": start.isoformat(),
        "period_end": (end - timedelta(days=1)).isoformat(),
        "sales": sales,
        "menus": menus,
        "forecast": forecast,
        "reviews": reviews,
        "weather": weather,
        "calendar": calendar,
        "insights": insights,
    }

