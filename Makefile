EXTENSION = nbrain_mena
DATA = sql/nbrain_mena--1.0.0.sql
REGRESS = nbrain_mena_test

PG_CONFIG = pg_config
PGXS := $(shell $(PG_CONFIG) --pgxs)
include $(PGXS)
