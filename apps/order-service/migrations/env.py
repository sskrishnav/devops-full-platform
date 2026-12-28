"""Runs the migrations against the app's database, with the same settings as the app."""

import logging

from alembic import context
from sqlalchemy import create_engine

from app.db import database_url
from app.models import Base

logging.basicConfig(level=logging.INFO)

with create_engine(database_url()).connect() as connection:
    context.configure(connection=connection, target_metadata=Base.metadata)
    with context.begin_transaction():
        context.run_migrations()
