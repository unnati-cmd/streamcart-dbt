import json
import random
import copy
from pathlib import Path
from datetime import datetime, timedelta, timezone
from collections import Counter

random.seed(42)

DATA_DIR = Path(__file__).resolve().parent / "raw_data"

NOW = datetime.now(timezone.utc).replace(tzinfo=None)

stats = Counter()


def read_jsonl(filename):

    file_path = DATA_DIR / filename

    with open(file_path, "r", encoding="utf-8") as file:

        return [
            json.loads(line)
            for line in file
            if line.strip()
        ]


def modify_orders(orders):

    modified_orders = []

    channel_mapping = {
        "mobile_app": "mobile_app",
        "web": "WEB",
        "partner_api": "Partner_API"
    }

    country_mapping = {
        "India": "IN",
        "United States": "US",
        "United Kingdom": "GB",
        "Germany": "DE",
        "Canada": "CA",
        "Australia": "AU"
    }

    for order in orders:

        order = copy.deepcopy(order)

        order["order"]["channel"] = channel_mapping[
            order["order"]["channel"]
        ]

        country = order["customer"]["address"]["country"]

        order["customer"]["address"]["country"] = (
            country_mapping[country]
        )

        stats["orders_processed"] += 1

        if order["metadata"]["is_test_event"]:
            stats["test_events"] += 1

        for item in order["order"]["items"]:

            # Missing quantity
            if random.random() < 0.03:

                item["qty"] = None

                stats["null_quantities"] += 1

            # Price stored as formatted text
            if random.random() < 0.10:

                item["unit_price"] = (
                    f"${item['unit_price']:.2f}"
                )

                stats["formatted_prices"] += 1

            # Excessive discount
            if random.random() < 0.04:

                item["discount_pct"] = random.choice([
                    70, 80, 90
                ])

                stats["excessive_discounts"] += 1

        loaded_at = NOW - timedelta(
            hours=random.randint(0, 72)
        )

        modified_orders.append({
            "data": order,
            "_loaded_at": loaded_at.isoformat(),
            "_source": order["order"]["channel"]
        })

    # Create 100 duplicate events

    duplicate_records = random.sample(
        modified_orders,
        100
    )

    for record in duplicate_records:

        duplicate = copy.deepcopy(record)

        original_timestamp = datetime.fromisoformat(
            record["_loaded_at"]
        )

        duplicate["_loaded_at"] = (
            original_timestamp + timedelta(minutes=30)
        ).isoformat()

        modified_orders.append(duplicate)

        stats["duplicate_events"] += 1

    return modified_orders


def modify_products(products):

    modified_products = []

    for product in products:

        product = copy.deepcopy(product)

        batch_day = random.randint(0, 4)

        loaded_at = NOW - timedelta(
            days=batch_day
        )

        product["updated_at"] = loaded_at.isoformat()

        modified_products.append({
            "data": product,
            "_loaded_at": loaded_at.isoformat()
        })

        stats["product_batch_" + str(batch_day)] += 1

    # Simulate reloaded and updated products

    selected_products = random.sample(
        modified_products,
        150
    )

    for record in selected_products:

        duplicate = copy.deepcopy(record)

        old_price = duplicate["data"]["pricing"]["price"]

        new_price = round(old_price * 1.10, 2)

        duplicate["data"]["pricing"]["price"] = new_price

        duplicate["data"]["stock"]["quantity"] = (
            random.randint(0, 500)
        )

        original_timestamp = datetime.fromisoformat(
            record["_loaded_at"]
        )

        new_timestamp = (
            original_timestamp + timedelta(hours=12)
        )

        duplicate["data"]["updated_at"] = (
            new_timestamp.isoformat()
        )

        duplicate["_loaded_at"] = (
            new_timestamp.isoformat()
        )

        modified_products.append(duplicate)

        stats["duplicate_product_records"] += 1

    return modified_products


def save_modified_jsonl(
    records,
    filename,
    introduce_duplicate_keys=False
):

    file_path = DATA_DIR / filename

    with open(file_path, "w", encoding="utf-8") as file:

        for record in records:

            json_string = json.dumps(record)

            if introduce_duplicate_keys:

                if random.random() < 0.05:

                    canonical_id = record["data"]["product_id"]

                    original = (
                        f'"product_id": "{canonical_id}"'
                    )

                    replacement = (
                        f'"product_id": "LEGACY_{canonical_id}", '
                        f'"product_id": "{canonical_id}"'
                    )

                    json_string = json_string.replace(
                        original,
                        replacement,
                        1
                    )

                    stats["duplicate_json_keys"] += 1

            file.write(json_string + "\n")

    print(f"Saved {len(records)} records to {filename}")



def main():

    print("Reading baseline data...\n")

    orders = read_jsonl("raw_orders.jsonl")

    products = read_jsonl("raw_products.jsonl")

    print("Introducing order data quality issues...")

    modified_orders = modify_orders(orders)

    print("Introducing product data quality issues...")

    modified_products = modify_products(products)

    save_modified_jsonl(
        modified_orders,
        "final_raw_orders.jsonl"
    )

    save_modified_jsonl(
        modified_products,
        "final_raw_products.jsonl",
        introduce_duplicate_keys=True
    )

    print("\n" + "=" * 50)

    print("DATA QUALITY SIMULATION REPORT")

    print("=" * 50)

    for key, value in sorted(stats.items()):

        print(f"{key:30}: {value}")

    print("=" * 50)

    print(f"Final order records: {len(modified_orders)}")

    print(f"Final product records: {len(modified_products)}")

    print(
        f"Total raw records: "
        f"{len(modified_orders) + len(modified_products)}"
    )


if __name__ == "__main__":

    main()