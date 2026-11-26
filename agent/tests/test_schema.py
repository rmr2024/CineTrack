from sqlalchemy import inspect
from sqlalchemy.dialects import postgresql
from sqlalchemy.schema import CreateIndex, CreateTable

from app import models  # noqa: F401
from app.db import Base


def test_schema_compiles_for_postgres():
    dialect = postgresql.dialect()
    for table in Base.metadata.sorted_tables:
        ddl = str(CreateTable(table).compile(dialect=dialect))
        assert table.name in ddl
        for index in table.indexes:
            str(CreateIndex(index).compile(dialect=dialect))
    assert "BYTEA" in str(CreateTable(Base.metadata.tables["movie_cache"]).compile(dialect=dialect))


def test_expected_indexes_exist(database):
    insp = inspect(database.engine)
    names = {ix["name"] for t in insp.get_table_names() for ix in insp.get_indexes(t)}
    assert {
        "ix_conversations_user_updated",
        "ix_messages_conversation_id",
        "ix_messages_user_created",
        "ix_watch_user_date",
        "ix_tool_calls_created_name",
        "ix_tool_calls_conversation",
        "ix_recommendations_user_tmdb",
        "ix_recommendations_message",
        "ix_movie_cache_embedding_model",
    } <= names
