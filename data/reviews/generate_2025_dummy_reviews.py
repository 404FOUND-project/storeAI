"""Generate 2025 dummy reviews in the format consumed by import_dummy_reviews."""

import csv
import random
import tempfile
from calendar import monthrange
from collections import Counter
from datetime import datetime, timezone
from pathlib import Path


CSV_PATH = Path(__file__).resolve().parents[1] / "dummy_reviews.csv"
MONTHLY_COUNTS = (37, 36, 39, 39, 41, 42, 44, 43, 43, 42, 40, 34)
FIELDS = (
    "menu_name",
    "content",
    "rating",
    "sentiment",
    "category",
    "source",
    "reviewed_at",
)

# Keep the existing seed command's sentiment, category, and rating profile.
TEMPLATES = (
    ("positive", "TASTE", "5.0", (
        "{m} 정말 맛있어요! 또 시킬 것 같아요.",
        "{m} 맛이 좋아서 다음에도 주문하고 싶어요.",
        "{m} 풍미가 좋아서 자주 찾게 될 것 같아요.",
    )),
    ("positive", "TASTE", "4.5", (
        "{m} 향이 좋고 깔끔해서 마음에 들었어요.",
        "{m} 향이 은은하고 뒷맛이 깔끔해 만족했어요.",
        "{m} 맛이 부담스럽지 않고 깔끔해서 좋았어요.",
    )),
    ("positive", "AMOUNT", "4.5", (
        "{m} 양이 푸짐해서 배부르게 먹었어요.",
        "{m} 양이 넉넉해서 든든하게 즐겼어요.",
        "{m} 양이 생각보다 푸짐해 만족스러웠어요.",
    )),
    ("positive", "PRICE", "4.5", (
        "{m} 가격 대비 만족스러워요. 가성비 좋네요.",
        "{m} 가격을 생각하면 충분히 만족스러운 메뉴예요.",
        "{m} 부담 없는 가격에 맛까지 좋아 만족했어요.",
    )),
    ("positive", "ATMOSPHERE", "5.0", (
        "{m} 먹으면서 매장 분위기도 좋아서 재방문하고 싶어요.",
        "{m} 매장 분위기와 잘 어울려 기분 좋게 즐겼어요.",
        "{m} 매장에서 여유롭게 먹기 좋아 다음에 또 오고 싶어요.",
    )),
    ("positive", "SERVICE", "4.5", (
        "{m} 주문했는데 직원분이 친절하고 빨리 나와서 좋았어요.",
        "{m} 주문할 때 안내도 친절하고 음식도 금방 나왔어요.",
        "{m} 직원분이 친절하게 응대해 주셔서 기분 좋았어요.",
    )),
    ("negative", "TASTE", "2.0", (
        "{m} 너무 달아서(또는 짜서) 아쉬웠어요.",
        "{m} 맛이 조금 강하게 느껴져 아쉬웠어요.",
        "{m} 단맛(또는 짠맛)이 강해 제 입맛에는 맞지 않았어요.",
    )),
    ("negative", "TASTE", "2.5", (
        "{m} 맛이 싱겁고 밍밍해요. 기대 이하였어요.",
        "{m} 맛이 조금 밋밋해서 기대했던 것보다는 아쉬웠어요.",
        "{m} 풍미가 약하게 느껴져 다음에는 다른 메뉴를 고를 것 같아요.",
    )),
    ("negative", "AMOUNT", "2.0", (
        "{m} 양이 너무 적어요. 한 입 거리예요.",
        "{m} 양이 기대보다 적어서 조금 아쉬웠어요.",
        "{m} 양이 넉넉하지 않아 더 주문해야 했어요.",
    )),
    ("negative", "PRICE", "2.0", (
        "{m} 가격이 좀 비싼 편이에요. 이 가격이면 아쉬워요.",
        "{m} 가격에 비해 만족도가 조금 아쉬웠어요.",
        "{m} 가격이 부담스러워 자주 주문하기는 어려울 것 같아요.",
    )),
    ("negative", "SERVICE", "2.0", (
        "{m} 주문하고 한참 기다렸어요. 너무 늦게 나와요.",
        "{m} 주문 후 음식이 나오기까지 오래 걸려 아쉬웠어요.",
        "{m} 기다리는 시간이 길어서 다음에는 개선되면 좋겠어요.",
    )),
    ("neutral", "TASTE", "3.0", (
        "{m} 그냥 무난해요. 특별한 건 없어요.",
        "{m} 맛은 무난하고 편하게 즐기기 괜찮았어요.",
        "{m} 특별히 기억에 남지는 않지만 무난했어요.",
    )),
    ("neutral", "ETC", "3.0", (
        "{m} 평범한 맛이에요. 나쁘지 않아요.",
        "{m} 전체적으로 평범해서 가볍게 즐기기 괜찮았어요.",
        "{m} 무난한 편이라 다음에는 다른 메뉴도 먹어보고 싶어요.",
    )),
    ("neutral", "TASTE", "3.5", (
        "{m}은 괜찮은데 다른 메뉴는 조금 아쉬웠어요.",
        "{m}은 괜찮았고 다른 메뉴도 한번 먹어보고 싶어요.",
        "{m}은 무난했지만 다른 메뉴가 더 취향에 맞을 것 같아요.",
    )),
)


def load_existing_rows():
    with CSV_PATH.open("r", encoding="utf-8-sig", newline="") as file:
        reader = csv.DictReader(file)
        if reader.fieldnames != list(FIELDS):
            raise ValueError(f"Unexpected CSV columns: {reader.fieldnames}")
        return list(reader)


def create_2025_rows(existing_rows):
    menus = list(dict.fromkeys(row["menu_name"] for row in existing_rows))
    if not menus or any(not menu for menu in menus):
        raise ValueError("The source CSV must contain non-empty menu_name values.")

    rng = random.Random(20250101)
    seen_content = {
        menu: {row["content"] for row in existing_rows if row["menu_name"] == menu}
        for menu in menus
    }
    menu_counts = Counter()
    generated = []

    for month, target_count in enumerate(MONTHLY_COUNTS, start=1):
        assigned_menus = menus[:]
        rng.shuffle(assigned_menus)
        for menu in assigned_menus:
            menu_counts[menu] += 1

        for _ in range(target_count - len(menus)):
            least_used = min(menu_counts[menu] for menu in menus)
            candidates = [menu for menu in menus if menu_counts[menu] == least_used]
            menu = rng.choice(candidates)
            assigned_menus.append(menu)
            menu_counts[menu] += 1

        rng.shuffle(assigned_menus)
        for menu in assigned_menus:
            eligible = []
            for sentiment, category, rating, variants in TEMPLATES:
                available = [text for text in variants if text.format(m=menu) not in seen_content[menu]]
                if available:
                    eligible.append((sentiment, category, rating, available))
            if not eligible:
                raise ValueError(f"No unused review text remains for menu: {menu}")

            sentiment, category, rating, variants = rng.choice(eligible)
            content = rng.choice(variants).format(m=menu)
            seen_content[menu].add(content)

            reviewed_at = datetime(
                2025,
                month,
                rng.randint(1, monthrange(2025, month)[1]),
                rng.randint(7, 13),
                rng.randint(0, 59),
                rng.randint(0, 59),
                rng.randint(0, 999999),
                tzinfo=timezone.utc,
            )
            generated.append({
                "menu_name": menu,
                "content": content,
                "rating": rating,
                "sentiment": sentiment,
                "category": category,
                "source": "DUMMY",
                "reviewed_at": reviewed_at.isoformat(timespec="microseconds"),
            })

    generated[0]["reviewed_at"] = datetime.fromisoformat(
        generated[0]["reviewed_at"]
    ).replace(month=1, day=1).isoformat(timespec="microseconds")
    generated[-1]["reviewed_at"] = datetime.fromisoformat(
        generated[-1]["reviewed_at"]
    ).replace(month=12, day=31).isoformat(timespec="microseconds")
    return generated


def main():
    existing_rows = load_existing_rows()
    preserved_rows = [
        row for row in existing_rows
        if not (row["reviewed_at"] or "").startswith("2025-")
    ]
    generated = create_2025_rows(preserved_rows)

    with tempfile.NamedTemporaryFile(
        "w",
        encoding="utf-8-sig",
        newline="",
        dir=CSV_PATH.parent,
        suffix=".tmp",
        delete=False,
    ) as temp_file:
        writer = csv.DictWriter(temp_file, fieldnames=FIELDS)
        writer.writeheader()
        writer.writerows(preserved_rows)
        writer.writerows(generated)
        temp_path = Path(temp_file.name)

    temp_path.replace(CSV_PATH)
    monthly_counts = Counter(row["reviewed_at"][5:7] for row in generated)
    print(
        f"Preserved {len(preserved_rows)} other-year rows; "
        f"generated {len(generated)} 2025 rows across "
        f"{len(monthly_counts)} months."
    )


if __name__ == "__main__":
    main()
