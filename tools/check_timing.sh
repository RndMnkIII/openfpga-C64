#!/usr/bin/env bash
# Exit 1 if the timing summary misses by more than is accepted for this core:
# setup down to -0.060 ns (a warning), no negative slack of any other kind.
awk -v tol="${SETUP_TOLERANCE:-0.060}" '
	/^Type/  { type = $0 }
	/^Slack/ { v = $3 + 0
	           if (v < 0) {
	               if (type ~ /Setup/ && v >= -tol) print "::warning::" v " ns setup slack, within tolerance: " type
	               else { print "timing not met (" v " ns): " type; bad = 1 }
	           } }
	/^Slack/ { n++ }
	END      { exit (bad || !n) }' "${1:-src/fpga/output_files/ap_core.sta.summary}"
