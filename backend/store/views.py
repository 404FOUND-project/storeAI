from django.db.models import ProtectedError
from rest_framework import generics, permissions
from rest_framework.authentication import TokenAuthentication
from rest_framework.response import Response
from rest_framework.views import APIView

from .models import Menu, Store
from .serializers import MenuSerializer, MyStoreSerializer
from .utils import get_my_store


class _Auth:
    authentication_classes = [TokenAuthentication]
    permission_classes = [permissions.IsAuthenticated]


class StoreListView(_Auth, generics.ListAPIView):
    """GET /store/ : ??留ㅼ옣 紐⑸줉 (愿由ъ옄???꾩껜)"""
    serializer_class = MyStoreSerializer

    def get_queryset(self):
        qs = Store.objects.all() if self.request.user.is_staff else Store.objects.filter(owner=self.request.user)
        return qs.order_by("id")


class StoreDetailView(_Auth, generics.RetrieveUpdateAPIView):
    """GET / PATCH /store/{id}/ : ??留ㅼ옣 ?곸꽭 議고쉶쨌?섏젙"""
    serializer_class = MyStoreSerializer

    def get_object(self):
        return get_my_store(self.request, self.kwargs["pk"])


class MenuListCreateView(_Auth, generics.ListCreateAPIView):
    """GET /store/{id}/menus/?category=而ㅽ뵾&is_active=true : 硫붾돱 紐⑸줉 / POST : 硫붾돱 ?깅줉"""
    serializer_class = MenuSerializer

    def get_queryset(self):
        store = get_my_store(self.request, self.kwargs["store_id"])
        qs = Menu.objects.filter(store=store).order_by("source_menu_id", "id")
        category = self.request.query_params.get("category")
        if category:
            qs = qs.filter(category=category)
        active = self.request.query_params.get("is_active")
        if active in ("true", "false"):
            qs = qs.filter(is_active=(active == "true"))
        return qs

    def list(self, request, *args, **kwargs):
        data = self.get_serializer(self.get_queryset(), many=True).data
        return Response({"count": len(data), "results": data})

    def perform_create(self, serializer):
        serializer.save(store=get_my_store(self.request, self.kwargs["store_id"]))


class MenuDetailView(_Auth, generics.RetrieveUpdateDestroyAPIView):
    """GET / PATCH / DELETE /store/{id}/menus/{pk}/"""
    serializer_class = MenuSerializer

    def get_queryset(self):
        return Menu.objects.filter(store=get_my_store(self.request, self.kwargs["store_id"]))

    def destroy(self, request, *args, **kwargs):
        try:
            return super().destroy(request, *args, **kwargs)
        except ProtectedError:
            return Response(
                {"error": "?먮ℓ 湲곕줉???덈뒗 硫붾돱????젣?????놁뒿?덈떎. is_active瑜?false濡?諛붽퓭 ?먮ℓ 以묒? 泥섎━?섏꽭??"},
                status=409,
            )


class MenuProfitabilityView(_Auth, APIView):
    """GET /store/{id}/menus/profitability/?days=30 : 硫붾돱蹂??먭?쨌留덉쭊쨌?먮ℓ?됀룹씤湲??쒖쐞"""

    def get(self, request, store_id):
        from .profitability import menu_profitability
        store = get_my_store(request, store_id)
        try:
            days = int(request.query_params.get("days", 0)) or None
        except ValueError:
            days = None
        return Response(menu_profitability(store.id, days))


class SetMenuRecommendView(_Auth, APIView):
    """GET /store/{id}/menus/set-recommend/?top=10 : ?먯＜ 媛숈씠 二쇰Ц?섎뒗 硫붾돱 議고빀 ???명듃 異붿쿇(500???좎씤)"""

    def get(self, request, store_id):
        from .setmenu import recommend_sets
        store = get_my_store(request, store_id)
        try:
            top = max(1, min(int(request.query_params.get("top", 10)), 50))
        except ValueError:
            top = 10
        return Response(recommend_sets(store.id, top))


class ReviewAnalysisView(_Auth, APIView):
    """GET /store/{id}/reviews/analysis/ : 硫붾돱蹂??먮ℓ?됀룰툖遺??鍮꾩쑉, 遺덈쭔 移댄뀒怨좊━, ?먭?/?띾낫 ?꾨낫"""

    def get(self, request, store_id):
        from review.insights import analysis
        store = get_my_store(request, store_id)
        return Response(analysis(store.id))

class ReviewReportView(_Auth, APIView):
    """Period-based review report API."""

    def get(self, request, store_id):
        from collections import Counter
        from datetime import date, datetime, time, timedelta

        from django.utils import timezone
        from rest_framework.exceptions import ValidationError
        from review.models import Review

        store = get_my_store(request, store_id)
        period = request.query_params.get("period", "daily")

        try:
            if period == "daily":
                start_date = date.fromisoformat(
                    request.query_params.get("date", "")
                )
                end_date = start_date + timedelta(days=1)

            elif period == "weekly":
                start_date = date.fromisoformat(
                    request.query_params.get("start_date", "")
                )
                if start_date.weekday() != 0:
                    raise ValueError("Weekly period must start on Monday.")
                end_date = start_date + timedelta(days=7)

            elif period == "monthly":
                year = int(request.query_params.get("year", ""))
                month = int(request.query_params.get("month", ""))
                start_date = date(year, month, 1)

                if month == 12:
                    end_date = date(year + 1, 1, 1)
                else:
                    end_date = date(year, month + 1, 1)

            else:
                raise ValueError("Invalid period.")

        except (ValueError, TypeError, OverflowError):
            raise ValidationError({
                "error": "Invalid report period.",
                "examples": {
                    "daily": "?period=daily&date=2026-11-29",
                    "weekly": "?period=weekly&start_date=2026-11-23",
                    "monthly": "?period=monthly&year=2026&month=11",
                },
            })

        current_tz = timezone.get_current_timezone()
        start_dt = timezone.make_aware(
            datetime.combine(start_date, time.min), current_tz
        )
        end_dt = timezone.make_aware(
            datetime.combine(end_date, time.min), current_tz
        )

        review_list = list(
            Review.objects.filter(
                store=store,
                reviewed_at__gte=start_dt,
                reviewed_at__lt=end_dt,
            )
            .select_related("menu")
            .order_by("-reviewed_at", "-id")
        )

        total = len(review_list)
        sentiment_counts = Counter(
            review.sentiment for review in review_list
        )

        def ratio(count):
            return round(count / total * 100, 1) if total else 0

        results = []
        for review in review_list:
            reviewed_at = timezone.localtime(review.reviewed_at)
            results.append({
                "id": review.id,
                "content": review.content,
                "reviewed_at": reviewed_at.isoformat(),
                "sentiment": review.sentiment,
                "category": review.category,
                "menu": review.menu.name if review.menu else None,
                "rating": (
                    str(review.rating)
                    if review.rating is not None else None
                ),
            })

        return Response({
            "store_id": store.id,
            "period": period,
            "start_date": start_date.isoformat(),
            "end_date": (end_date - timedelta(days=1)).isoformat(),
            "total_reviews": total,
            "sentiment": {
                "positive": sentiment_counts.get("positive", 0),
                "negative": sentiment_counts.get("negative", 0),
                "neutral": sentiment_counts.get("neutral", 0),
            },
            "sentiment_ratio": {
                "positive": ratio(sentiment_counts.get("positive", 0)),
                "negative": ratio(sentiment_counts.get("negative", 0)),
                "neutral": ratio(sentiment_counts.get("neutral", 0)),
            },
            "reviews": results,
        })

