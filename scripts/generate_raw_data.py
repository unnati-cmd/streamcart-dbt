import random
import json
from datetime import datetime, timedelta
from pathlib import Path

random.seed(42)

NUM_ORDERS = 2500
NUM_PRODUCTS = 2500
NUM_CUSTOMERS = 800

NOW = datetime.now()

OUTPUT_DIR = Path(__file__).resolve().parent / "raw_data"
OUTPUT_DIR.mkdir(exist_ok=True)

CATEGORIES = [
    "Electronics",
    "Clothing",
    "Home & Kitchen",
    "Beauty",
    "Sports"
]

COUNTRIES = {
    "India": "INR",
    "United States": "USD",
    "United Kingdom": "GBP",
    "Germany": "EUR",
    "Canada": "CAD",
    "Australia": "AUD"
}

CHANNELS = [
    "mobile_app",
    "web",
    "partner_api"
]


PRODUCT_NAMES = {
    "Electronics": [
        "Wireless Headphones",
        "Bluetooth Speaker",
        "Smart Watch",
        "Keyboard",
        "Power Bank"
    ],
    "Clothing": [
        "Cotton T-Shirt",
        "Denim Jeans",
        "Jacket",
        "Sweatshirt",
        "Formal Shirt"
    ],
    "Home & Kitchen": [
        "Coffee Maker",
        "Water Bottle",
        "Cookware Set",
        "Table Lamp",
        "Storage Container"
    ],
    "Beauty": [
        "Face Wash",
        "Shampoo",
        "Moisturizer",
        "Sunscreen",
        "Body Lotion"
    ],
    "Sports": [
        "Yoga Mat",
        "Running Shoes",
        "Dumbbells",
        "Resistance Band",
        "Skipping Rope"
    ]
}


def generate_products():

    products = []

    for i in range(1, NUM_PRODUCTS + 1):

        category = random.choice(CATEGORIES)

        product_name = random.choice(
            PRODUCT_NAMES[category]
        )

        price = round(
            random.uniform(10, 500), 2
        )

        updated_at = NOW - timedelta(
            days=random.randint(0, 4)
        )

        product = {
            "product_id": f"PROD{i:05d}",
            "product_name": f"{product_name} {i}",
            "category": category,
            "brand": random.choice([
                "Nova", "Urban", "Prime",
                "Elite", "Core"
            ]),
            "pricing": {
                "price": price,
                "currency": "USD",
                "cost_price": round(price * 0.6, 2)
            },
            "stock": {
                "quantity": random.randint(0, 500),
                "warehouse": random.choice([
                    "WH01", "WH02", "WH03"
                ])
            },
            "specifications": {
                "color": random.choice([
                    "Black", "White", "Blue", "Red"
                ]),
                "weight": round(
                    random.uniform(0.1, 5), 2
                )
            },
            "is_active": random.choice([
                True, True, True, False
            ]),
            "updated_at": updated_at.isoformat()
        }

        products.append(product)

    return products


LOCATIONS = [
    ("Ahmedabad", "Gujarat", "India"),
    ("New York", "New York", "United States"),
    ("London", "England", "United Kingdom"),
    ("Berlin", "Berlin", "Germany"),
    ("Toronto", "Ontario", "Canada"),
    ("Sydney", "New South Wales", "Australia")
]

FIRST_NAMES = [
    "Aarav", "Diya", "Emma", "James",
    "Olivia", "Noah", "Rohan", "Meera"
]

LAST_NAMES = [
    "Sharma", "Patel", "Smith", "Brown",
    "Wilson", "Singh", "Taylor", "Verma"
]


def generate_customers():

    customers = []

    for i in range(1, NUM_CUSTOMERS + 1):

        first_name = random.choice(FIRST_NAMES)
        last_name = random.choice(LAST_NAMES)

        city, state, country = random.choice(
            LOCATIONS
        )

        customer = {
            "id": f"CUST{i:05d}",
            "name": f"{first_name} {last_name}",
            "email": (
                f"{first_name}.{last_name}{i}"
                "@example.com"
            ).lower(),
            "phone": (
                f"+91 {random.randint(6000000000, 9999999999)}"
                if country == "India"
                else str(random.randint(
                    2000000000, 9999999999
                ))
            ),
            "tier": random.choice([
                "Gold",
                "Silver",
                "Standard",
                None
            ]),
            "address": {
                "city": city,
                "state": state,
                "country": country
            }
        }

        customers.append(customer)

    return customers


def generate_orders(products, customers):

    orders = []

    for i in range(1, NUM_ORDERS + 1):

        customer = random.choice(customers)

        country = customer["address"]["country"]

        currency = COUNTRIES[country]

        order_date = NOW - timedelta(
            days=random.randint(0, 180),
            seconds=random.randint(0, 86399)
        )

        selected_products = random.sample(
            products,
            random.randint(1, 5)
        )

        items = []
        total_amount = 0

        for product in selected_products:

            qty = random.randint(1, 5)

            unit_price = product["pricing"]["price"]

            discount_pct = random.choice([
                0, 5, 10, 15, 20, 30, 50
            ])

            item_amount = round(
                qty * unit_price *
                (1 - discount_pct / 100),
                2
            )

            total_amount += item_amount

            item = {
                "product_id": product["product_id"],
                "qty": qty,
                "unit_price": unit_price,
                "discount_pct": discount_pct
            }

            items.append(item)

        order = {
            "event_id": f"EVT{i:05d}",

            "event_type": "order_placed",

            "occurred_at": order_date.strftime(
                "%d/%m/%Y %H:%M:%S"
            ),

            "customer": customer.copy(),

            "order": {
                "order_id": f"ORD{i:05d}",

                "channel": random.choice(CHANNELS),

                "placed_at": order_date.isoformat(),

                "currency": currency,

                "total_amount": round(total_amount, 2),

                "items": items,

                "payment": {
                    "method": random.choice([
                        "credit_card",
                        "debit_card",
                        "wallet",
                        "bank_transfer"
                    ]),

                    "status": random.choice([
                        "completed",
                        "completed",
                        "completed",
                        "pending",
                        "failed"
                    ]),

                    "gateway": random.choice([
                        "stripe",
                        "paypal",
                        "razorpay"
                    ])
                }
            },

            "metadata": {
                "app_version": random.choice([
                    "1.0.0",
                    "1.1.0",
                    "2.0.0"
                ]),

                "is_test_event": random.random() < 0.02
            }
        }

        orders.append(order)

    return orders


def save_jsonl(records, filename):

    file_path = OUTPUT_DIR / filename

    with open(file_path, "w", encoding="utf-8") as file:

        for record in records:

            file.write(json.dumps(record) + "\n")

    print(f"Generated {len(records)} records: {file_path}")


def main():

    print("Generating StreamCart data...")

    products = generate_products()

    customers = generate_customers()

    orders = generate_orders(
        products,
        customers
    )

    save_jsonl(products, "raw_products.jsonl")

    save_jsonl(orders, "raw_orders.jsonl")

    print("\nData generation completed!")

    print(f"Products: {len(products)}")
    print(f"Customers: {len(customers)}")
    print(f"Orders: {len(orders)}")

    total_items = sum(
        len(order["order"]["items"])
        for order in orders
    )

    print(f"Total order items: {total_items}")


if __name__ == "__main__":

    main()