.PHONY: build run demo test verify dependencies

build:
	./script/build_and_run.sh --build

run:
	./script/build_and_run.sh

demo:
	./script/build_and_run.sh --demo

verify:
	./script/build_and_run.sh --verify

dependencies:
	./script/dependencies.sh

test: dependencies
	swift test --enable-code-coverage

.PHONY: icon
icon:
	swift script/icon.swift
