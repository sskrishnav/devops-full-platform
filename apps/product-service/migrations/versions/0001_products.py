"""Products table, with the shop's three products."""

import sqlalchemy as sa
from alembic import op

revision: str = "0001"
down_revision: str | None = None


def upgrade() -> None:
    products = op.create_table(
        "products",
        sa.Column("id", sa.Integer, primary_key=True),
        sa.Column("name", sa.String(100), nullable=False),
        sa.Column("price", sa.Numeric(10, 2), nullable=False),
    )
    op.bulk_insert(
        products,
        [
            {"name": "Coffee mug", "price": "12.50"},
            {"name": "Notebook", "price": "7.90"},
            {"name": "Desk lamp", "price": "34.00"},
        ],
    )


def downgrade() -> None:
    op.drop_table("products")
