# Changelog

All notable changes to this module are documented in this file. The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and versions follow [Semantic Versioning](https://semver.org/). When you publish a version, the section for that version is sent as its release notes.

## [Unreleased]

## [1.0.0] - 2026-12-15

### Added

- Relay that polls an HTTP source for temperature readings in Celsius, adds a Fahrenheit value and forwards them to an HTTP destination.
- Observations on port `9600` at `/metrics`, in the same format as the Helin Data Collector, so the module shows up with live status in **Data pipelines**.
- Readings without a string `asset` or a numeric `temperature_c` are discarded and counted in `edge_module_discarded_total`.
