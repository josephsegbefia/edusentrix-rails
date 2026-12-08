# Coolify / container process roles (ED2-DEP-01). Not used for local `bin/dev`.
web: ./bin/thrust ./bin/rails server
worker: RUN_DB_PREPARE=false bin/jobs
release: RUN_DB_PREPARE=true bin/rails db:prepare
