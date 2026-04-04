#!/usr/bin/env make

# =============================================================================
# 🎯 Переменные
# =============================================================================

# Docker Compose команды
DOCKER_COMPOSE := docker compose
COMPOSE_FILE_BASE := docker-compose.yml
COMPOSE_FILE_DEV := docker-compose.dev.yml

# Флаги для разных режимов
COMPOSE_CMD_PROD := $(DOCKER_COMPOSE) -f $(COMPOSE_FILE_BASE)
COMPOSE_CMD_DEV := $(DOCKER_COMPOSE) -f $(COMPOSE_FILE_BASE) -f $(COMPOSE_FILE_DEV)

# Проект
PROJECT_NAME := ems-platform
export COMPOSE_PROJECT_NAME := $(PROJECT_NAME)

# Образы
REGISTRY ?= ems
VERSION ?= latest
BUILD_SERVICES ?= ems-keycloak ems-postgres ems-gateway ems-service

# Сеть и тома
NETWORK_NAME := $(PROJECT_NAME)_default
VOLUME_PREFIX := $(PROJECT_NAME)_

# Цвета для вывода (для удобства чтения)
BLUE := \033[34m
GREEN := \033[32m
YELLOW := \033[33m
RED := \033[31m
NC := \033[0m # No Color

# =============================================================================
# 🎯 Цели по умолчанию
# =============================================================================

.DEFAULT_GOAL := help

.PHONY: help
help: ## 📚 Показать справку по доступным командам
	@echo -e "$(BLUE)EMS Platform — Makefile Help$(NC)"
	@echo -e "Использование: make <target>\n"
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | \
		awk 'BEGIN {FS = ":.*?## "}; {printf "  $(GREEN)%-25s$(NC) %s\n", $$1, $$2}'
	@echo ""
	@echo -e "$(YELLOW)Примеры:$(NC)"
	@echo "  make up-dev          # Запустить локальную разработку с пересборкой"
	@echo "  make up-prod         # Запустить production-конфигурацию"
	@echo "  make build-images    # Собрать все Docker-образы"
	@echo "  make logs            # Просмотреть логи всех сервисов"

# =============================================================================
# 🚀 Запуск / Остановка
# =============================================================================

.PHONY: up-dev
up-dev: ## 🔧 Запустить dev-окружение (с сборкой и hot-reload)
	@echo -e "$(GREEN)▶ Запуск dev-окружения...$(NC)"
	$(COMPOSE_CMD_DEV) up --build -d

.PHONY: up-prod
up-prod: ## 🟢 Запустить production-окружение (только готовые образы)
	@echo -e "$(GREEN)▶ Запуск production-окружения...$(NC)"
	$(COMPOSE_CMD_PROD) up -d

.PHONY: up
up: up-dev ## Запустить (алиас на dev по умолчанию)

.PHONY: down
down: ## 🛑 Остановить и удалить контейнеры (сохраняя volumes)
	@echo -e "$(YELLOW)▶ Остановка сервисов...$(NC)"
	$(COMPOSE_CMD_DEV) down

.PHONY: down-volumes
down-volumes: ## 💥 Остановить и удалить ВСЁ (включая volumes и сети)
	@echo -e "$(RED)⚠ Удаление данных — это необратимо!$(NC)"
	@read -p "Продолжить? [y/N] " -n 1 -r; echo; \
	if [[ $$REPLY =~ ^[Yy]$$ ]]; then \
		$(COMPOSE_CMD_DEV) down -v --remove-orphans; \
	fi

.PHONY: restart
restart: down up ## 🔄 Перезапустить dev-окружение

# =============================================================================
# 🏗️ Сборка образов
# =============================================================================

.PHONY: build
build: ## 📦 Собрать образы для dev (локально)
	@echo -e "$(GREEN)▶ Сборка dev-образов...$(NC)"
	$(COMPOSE_CMD_DEV) build $(BUILD_SERVICES)

.PHONY: build-prod
build-prod: ## 📦 Собрать продакшен-образы (без dev-слоёв)
	@echo -e "$(GREEN)▶ Сборка production-образов...$(NC)"
	$(COMPOSE_CMD_PROD) build $(BUILD_SERVICES)

.PHONY: build-images
build-images: ## 🚀 Собрать и тегировать образы для публикации в реестр
	@echo -e "$(GREEN)▶ Сборка образов для реестра $(REGISTRY):$(VERSION)...$(NC)"
	@for service in $(BUILD_SERVICES); do \
		echo "  • $$service"; \
		$(COMPOSE_CMD_PROD) build -t $(REGISTRY)/$$service:$(VERSION) $$service; \
	done

.PHONY: push-images
push-images: ## 📤 Опубликовать собранные образы в реестр
	@echo -e "$(GREEN)▶ Push образов в $(REGISTRY):$(VERSION)...$(NC)"
	@for service in $(BUILD_SERVICES); do \
		echo "  • $(REGISTRY)/$$service:$(VERSION)"; \
		docker push $(REGISTRY)/$$service:$(VERSION); \
	done

# =============================================================================
# 🐛 Отладка и логи
# =============================================================================

.PHONY: logs
logs: ## 📋 Показать логи всех сервисов (follow mode)
	$(COMPOSE_CMD_DEV) logs -f

.PHONY: logs-%
logs-%: ## 📋 Показать логи конкретного сервиса (make logs-ems-postgres)
	$(COMPOSE_CMD_DEV) logs -f $*

.PHONY: ps
ps: ## 📊 Показать статус запущенных сервисов
	$(COMPOSE_CMD_DEV) ps

.PHONY: exec
exec: ## 💻 Подключиться к контейнеру (укажите SERVICE и CMD)
	@echo "Использование: make exec SERVICE=ems-postgres CMD=bash"
	@echo "Пример: make exec SERVICE=ems-keycloak CMD='kc.sh start --optimized'"

.PHONY: exec-%
exec-%: ## 💻 Быстрый exec в сервис (make exec-ems-postgres CMD=bash)
	$(COMPOSE_CMD_DEV) exec $* ${CMD:-bash}

.PHONY: shell
shell: exec ## Алиас на exec

# =============================================================================
# 🧪 Тестирование и качество
# =============================================================================

.PHONY: test
test: ## 🧪 Запустить тесты (определите в docker-compose.dev.yml сервис test)
	@echo -e "$(GREEN)▶ Запуск тестов...$(NC)"
	$(COMPOSE_CMD_DEV) run --rm ems-service-test

.PHONY: lint-compose
lint-compose: ## 🔍 Проверить docker-compose файлы на валидность
	@echo -e "$(GREEN)▶ Валидация compose-файлов...$(NC)"
	$(COMPOSE_CMD_PROD) config --quiet && echo -e "$(GREEN)✓ Все файлы валидны$(NC)"

.PHONY: show-config
show-config: ## 🔍 Показать финальную конфигурацию после слияния (dev)
	$(COMPOSE_CMD_DEV) config

.PHONY: show-config-prod
show-config-prod: ## 🔍 Показать финальную конфигурацию после слияния (prod)
	$(COMPOSE_CMD_PROD) config

# =============================================================================
# 🧹 Очистка
# =============================================================================

.PHONY: clean
clean: ## 🧹 Удалить остановленные контейнеры и dangling-образы
	@echo -e "$(YELLOW)▶ Очистка...$(NC)"
	docker container prune -f
	docker image prune -f

.PHONY: clean-all
clean-all: down-volumes ## 💥 Полная очистка: удалить всё, включая образы проекта
	@echo -e "$(RED)▶ Полная очистка проекта...$(NC)"
	@for service in $(BUILD_SERVICES); do \
		docker rmi -f $(REGISTRY)/$$service:$(VERSION) 2>/dev/null || true; \
	done
	docker image prune -a -f

# =============================================================================
# 📦 Работа с данными
# =============================================================================

.PHONY: db-dump
db-dump: ## 💾 Создать дамп PostgreSQL (сохраняет в ./backups/)
	@mkdir -p backups
	@echo -e "$(GREEN)▶ Создание дампа БД...$(NC)"
	$(COMPOSE_CMD_DEV) exec -T ems-postgres pg_dump -U postgres > backups/pg_$(shell date +%Y%m%d_%H%M%S).sql

.PHONY: db-restore
db-restore: ## ♻️ Восстановить БД из дампа (укажите FILE=путь/к/файлу.sql)
ifndef FILE
	@echo -e "$(RED)❌ Укажите FILE: make db-restore FILE=backups/pg_20240101_120000.sql$(NC)"
	@exit 1
endif
	@echo -e "$(YELLOW)⚠ Восстановление перезапишет текущую БД!$(NC)"
	@read -p "Продолжить? [y/N] " -n 1 -r; echo; \
	if [[ $$REPLY =~ ^[Yy]$$ ]]; then \
		cat $(FILE) | $(COMPOSE_CMD_DEV) exec -T ems-postgres psql -U postgres; \
	fi

# =============================================================================
# 🔄 CI/CD хелперы
# =============================================================================

.PHONY: ci-build
ci-build: ## 🏭 Сборка для CI (без интерактива, с кэшем)
	$(COMPOSE_CMD_PROD) build --pull --cache-from=$(REGISTRY)/ems-keycloak:latest $(BUILD_SERVICES)

.PHONY: ci-test
ci-test: ## 🧪 Запуск тестов в CI
	$(COMPOSE_CMD_PROD) run --rm ems-service-test

# =============================================================================
# ⚙️ Внутренние утилиты
# =============================================================================

# Проверка наличия docker
check-docker:
	@command -v docker >/dev/null 2>&1 || { echo -e "$(RED)❌ Docker не установлен$(NC)"; exit 1; }
	@command -v docker-compose >/dev/null 2>&1 || command -v docker >/dev/null 2>&1 || { echo -e "$(RED)❌ Docker Compose не найден$(NC)"; exit 1; }

# Алиасы для удобства
.PHONY: start stop status
start: up-dev
stop: down
status: ps

# =============================================================================
# 🎯 Специфичные сервисные команды (примеры)
# =============================================================================

.PHONY: keycloak-console
keycloak-console: ## 🔑 Открыть Keycloak Admin Console в браузере
	@echo -e "$(GREEN)▶ Открываю http://localhost:8080/admin$(NC)"
	@open http://localhost:8080/admin 2>/dev/null || xdg-open http://localhost:8080/admin 2>/dev/null || echo "Откройте вручную: http://localhost:8080/admin"

.PHONY: postgres-cli
postgres-cli: ## 🗄️ Подключиться к PostgreSQL через psql
	$(COMPOSE_CMD_DEV) exec ems-postgres psql -U postgres

# =============================================================================
# 🛡️ Безопасность
# =============================================================================

.PHONY: check-secrets
check-secrets: ## 🔐 Проверить, что секреты не захардкожены в compose-файлах
	@echo -e "$(GREEN)▶ Проверка на хардкод-секреты...$(NC)"
	@grep -r "password.*:" compose/ --include="*.yml" | grep -v '\$${' | grep -v '##' && \
		{ echo -e "$(RED)❌ Найдены потенциальные секреты!$(NC)"; exit 1; } || \
		echo -e "$(GREEN)✓ Секреты вынесены в переменные$(NC)"