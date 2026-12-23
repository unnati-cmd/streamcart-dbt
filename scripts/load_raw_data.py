import os
from pathlib import Path

import snowflake.connector


DATA_DIR = Path(__file__).resolve().parent / "raw_data"

ORDERS_FILE = DATA_DIR / "final_raw_orders.jsonl"

PRODUCTS_FILE = DATA_DIR / "final_raw_products.jsonl"

STAGE = "@STREAMCART_DB.RAW_STREAMCART.STREAMCART_STAGE"

FILE_FORMAT = "STREAMCART_DB.RAW_STREAMCART.STREAMCART_JSON_FORMAT"



def get_connection():

    password = os.getenv("SNOWFLAKE_PASSWORD")

    if not password:

        raise ValueError(
            "SNOWFLAKE_PASSWORD environment variable is missing."
        )

    conn = snowflake.connector.connect(
        account=os.environ["SNOWFLAKE_ACCOUNT"],
        user=os.environ["SNOWFLAKE_USER"],
        warehouse=os.environ["SNOWFLAKE_WAREHOUSE"],
        database=os.environ["SNOWFLAKE_DATABASE"],
        schema=os.environ["SNOWFLAKE_SCHEMA"],
        password=password,
        role=os.environ["SNOWFLAKE_ROLE"],
        authenticator="username_password_mfa"
    )

    print("Connected to Snowflake successfully.")

    return conn



def upload_file(cursor, file_path, stage_folder):

    if not file_path.exists():

        raise FileNotFoundError(file_path)

    file_uri = file_path.resolve().as_uri()

    print(f"\nUploading {file_path.name}...")

    query = f"""
        PUT '{file_uri}'
        {STAGE}/{stage_folder}/
        AUTO_COMPRESS = TRUE
        OVERWRITE = TRUE
    """

    cursor.execute(query)

    for row in cursor.fetchall():

        print(row)

    print(f"Upload command completed: {file_path.name}")


def load_orders(cursor):

    print("\nLoading RAW_ORDERS...")

    query = f"""
        COPY INTO RAW_ORDERS (
            DATA,
            _LOADED_AT,
            _SOURCE
        )
        FROM (
            SELECT
                $1:data,
                $1:_loaded_at::TIMESTAMP_NTZ,
                $1:_source::VARCHAR
            FROM {STAGE}/orders/
        )
        FILE_FORMAT = (
            FORMAT_NAME = '{FILE_FORMAT}'
        )
        ON_ERROR = 'ABORT_STATEMENT'
    """

    cursor.execute(query)

    for row in cursor.fetchall():

        print(row)


def load_products(cursor):

    print("\nLoading RAW_PRODUCTS...")

    query = f"""
        COPY INTO RAW_PRODUCTS (
            DATA,
            _LOADED_AT
        )
        FROM (
            SELECT
                $1:data,
                $1:_loaded_at::TIMESTAMP_NTZ
            FROM {STAGE}/products/
        )
        FILE_FORMAT = (
            FORMAT_NAME = '{FILE_FORMAT}'
        )
        ON_ERROR = 'ABORT_STATEMENT'
    """

    cursor.execute(query)

    for row in cursor.fetchall():

        print(row)


def get_row_count(cursor, table_name):

    cursor.execute(
        f"SELECT COUNT(*) FROM {table_name}"
    )

    return cursor.fetchone()[0]


def validate_data(cursor):

    order_count = get_row_count(
        cursor, "RAW_ORDERS"
    )

    product_count = get_row_count(
        cursor, "RAW_PRODUCTS"
    )

    print("\n" + "=" * 50)

    print("SNOWFLAKE INGESTION REPORT")

    print("=" * 50)

    print(f"RAW_ORDERS   : {order_count}")

    print(f"RAW_PRODUCTS : {product_count}")

    print(f"TOTAL        : {order_count + product_count}")

    print("=" * 50)

    if order_count != 2600 or product_count != 2650:

        raise ValueError(
            "Loaded row counts do not match expected counts."
        )

    print("All record counts validated successfully.")


def main():

    connection = None

    cursor = None

    try:

        connection = get_connection()

        cursor = connection.cursor()

        # Prevent accidental duplicate initial loading

        if (
            get_row_count(cursor, "RAW_ORDERS") != 0
            or
            get_row_count(cursor, "RAW_PRODUCTS") != 0
        ):

            raise RuntimeError(
                "Raw tables are not empty. "
                "Initial ingestion stopped."
            )

        # Upload files

        upload_file(
            cursor,
            ORDERS_FILE,
            "orders"
        )

        upload_file(
            cursor,
            PRODUCTS_FILE,
            "products"
        )

        # Load files into tables

        load_orders(cursor)

        load_products(cursor)

        # Validate loaded data

        validate_data(cursor)

        # Commit successful ingestion

        connection.commit()

        print("\nData ingestion completed successfully!")

    except Exception as error:

        if connection is not None:

            connection.rollback()

        print(f"\nIngestion failed: {error}")

        raise

    finally:

        if cursor is not None:

            cursor.close()

        if connection is not None:

            connection.close()

        print("Snowflake connection closed.")


if __name__ == "__main__":

    main()