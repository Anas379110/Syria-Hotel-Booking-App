"""Create the tables. The hotel catalog starts empty: staff add hotels through POST /api/hotels."""
from app.main import Base, engine

Base.metadata.create_all(engine)
