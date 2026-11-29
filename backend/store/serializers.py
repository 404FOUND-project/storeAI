from rest_framework import serializers

from .models import Menu, Store


class MyStoreSerializer(serializers.ModelSerializer):
    class Meta:
        model = Store
        fields = [
            "id",
            "name",
            "address",
            "phone",
            "business_number",
            "latitude",
            "longitude",
            "created_at",
        ]
        read_only_fields = ["id", "created_at"]


class MenuSerializer(serializers.ModelSerializer):
    class Meta:
        model = Menu
        fields = [
            "id",
            "pos_code",
            "name",
            "category",
            "price",
            "cost",
            "cost_status",
            "cost_calculated_at",
            "is_active",
            "serving_temperature",
            "create_at",
            "update_at",
        ]
        read_only_fields = [
            "id",
            "pos_code",
            "cost",
            "cost_status",
            "cost_calculated_at",
            "serving_temperature",
            "create_at",
            "update_at",
        ]

    def validate_price(self, value):
        if value <= 0:
            raise serializers.ValidationError("가격은 0보다 커야 합니다.")
        return value