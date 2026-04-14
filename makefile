define PRINT_HELP_PYSCRIPT
import re, sys

print("make option")
print("  --option:")
for line in sys.stdin:
    match = re.match(r'^([0-9a-zA-Z_-]+):.*?## (.*)$$', line)
    if match:
        target, help = match.groups()
        print("    {:<20}{}".format(target, help))
endef
export PRINT_HELP_PYSCRIPT

NJOBS := $(shell expr `python -c "from multiprocessing import cpu_count; print(cpu_count())"` - 1)
BROWSER := python -c "$$BROWSER_PYSCRIPT"
SOURCES := app
# 定义 FIND 别名，忽略 .vend 和 .git 目录
FIND = find . -not -path "./.venv/*" -not -path "./.git/*"

help: ## 帮助信息
	@python -c "$$PRINT_HELP_PYSCRIPT" < $(MAKEFILE_LIST)

lint-mypy: ## 类型注解检查
	mypy ${SOURCES}

lint-black: ## 格式化检查
	black ${SOURCES} --check --target-version py313

lint-isort: ## import排序检查
	isort --check-only ${SOURCES}

lint-flake8: ## flake8检查
	flake8 ${SOURCES} --jobs=$(NJOBS)

lint-pylint: ## pylint检查
	pylint ${SOURCES} --jobs=$(NJOBS)

lint-bandit: ## 代码风险检查
	bandit -c pyproject.toml -r ${SOURCES}

lint: lint-mypy lint-black lint-isort lint-flake8 lint-pylint lint-bandit ## 检查代码

test: ## 单元测试
	pytest -svv --cov=app --cov-fail-under=50 --cov-report=term-missing tests

format: ## 代码格式化
	autoflake --remove-all-unused-imports --recursive --remove-unused-variables --in-place ${SOURCES} --exclude=__init__.py
	isort ${SOURCES}
	black ${SOURCES} --target-version py313

clean-pyc: ## 清理 Python 运行文件
	$(FIND) -name '*.pyc' -exec rm -f {} +
	$(FIND) -name '*.pyo' -exec rm -f {} +
	$(FIND) -name '*~' -exec rm -f {} +
	$(FIND) -name '*.log' -exec rm -f {} +
	$(FIND) -name '*.log.*' -exec rm -f {} +
	$(FIND) -name '__pycache__' -exec rm -rf {} +
	$(FIND) -name '.mypy_cache' -exec rm -rf {} +
	$(FIND) -name '*.egg-info' -exec rm -rf {} +
	$(FIND) -name '.DS_Store' -exec rm -rf {} +
	$(FIND) -name 'redbeat.RedBeatScheduler' -exec rm -rf {} +
	$(FIND) -name 'celerybeat-schedule' -exec rm -rf {} +
	$(FIND) -name 'celerybeat.pid' -exec rm -rf {} +

clean-test: ## 清理测试文件
	$(FIND) -name '.pytest_cache' -exec rm -rf {} +
	$(FIND) -name '.coverage*' -exec rm -rf {} +
	$(FIND) -name 'pytest_coverage*.xml' -exec rm -rf {} +
	$(FIND) -name 'pytest_result*.xml' -exec rm -rf {} +
	$(FIND) -name 'htmlcov' -exec rm -rf {} +
	$(FIND) -name '.benchmarks' -exec rm -rf {} +

clean: clean-pyc clean-test ## 清理所有不该进代码库的文件

gen-deps: ## 生成依赖文件
# 	uv pip compile pyproject.toml --emit-index-url -o requirements.txt
# 	uv pip compile pyproject.toml --emit-index-url -o requirements-dev.txt --group dev

	uv export --no-hashes --no-dev --format=requirements-txt >> requirements.txt
	uv export --no-hashes --dev --format=requirements-txt >> requirements-dev.txt

upgrade-deps: ## 依赖文件升级
	uv lock --upgrade
	$(MAKE) gen-deps

upgrade-pkg: ## upgrade a single package, e.g. make upgrade-pkg PKG=redis
	uv add $(PKG) --upgrade-package $(PKG)
	$(MAKE) gen-deps
