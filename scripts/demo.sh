#!/bin/bash
# Plays every mood and idle action on a loop. Press Ctrl+C to stop.
cd "$(dirname "$0")/.."
/usr/bin/xcrun swift build -c release && exec .build/release/AgentCat --demo
