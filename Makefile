MAKEFLAGS += -k
.PHONY: check check-policy check-rules check-settings checkout-home setup

check: check-policy check-rules check-settings

check-policy:
	uv run --locked francis check policy hooks/policy.toml

check-rules:
	uv run --locked francis check rules hooks/text-rules

check-settings:
	uv run --locked francis claude check-settings settings.json

checkout-home:
	git -C $(HOME)/.claude init
	git -C $(HOME)/.claude config remote.origin.url "$$(git remote get-url origin)"
	git -C $(HOME)/.claude config remote.origin.fetch '+refs/heads/*:refs/remotes/origin/*'
	git -C $(HOME)/.claude fetch origin
	git -C $(HOME)/.claude checkout -t origin/master
	$(MAKE) -C $(HOME)/.claude setup

setup:
	@for tool in uv git jq; do \
		command -v $$tool >/dev/null || { echo "setup needs $$tool on PATH"; exit 1; }; \
	done
	uv sync --locked
	uv run --locked pre-commit install
