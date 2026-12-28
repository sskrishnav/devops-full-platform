"""The database connection, from the DB_* settings the platform gives the app."""

import os
from collections.abc import Iterator
from functools import cache

from sqlalchemy import URL, Engine, create_engine
from sqlalchemy.orm import Session


def database_url() -> URL:
    return URL.create(
        "postgresql+psycopg",
        username=os.environ["DB_USER"],
        password=os.environ["DB_PASSWORD"],
        host=os.environ["DB_HOST"],
        port=int(os.environ["DB_PORT"]),
        database=os.environ["DB_NAME"],
    )


@cache
def engine() -> Engine:
    return create_engine(database_url(), pool_pre_ping=True)


def session() -> Iterator[Session]:
    with Session(engine()) as db:
        yield db
