# Graduate Scheduling Evaluation Results

Dataset version: 1.0.0
Generated: 2026-12-13T16:20:21.720654Z
Scenarios: 20

## Overall Results

| Metric | Deadline-first | Intelligent | Optimized |
|---|---:|---:|---:|
| Required study minutes | 7710 | 7710 | 7710 |
| Scheduled study minutes | 5925 | 5925 | 5925 |
| Unscheduled study minutes | 1785 | 1785 | 1785 |
| Fully scheduled assignments | 38 | 33 | 38 |
| Workload completion (%) | 76.8482 | 76.8482 | 76.8482 |
| Assignment completion (%) | 77.5510 | 67.3469 | 77.5510 |
| Average deadline risk (0–1) | 0.2755 | 0.3452 | 0.2755 |
| Average workload imbalance | 45.7964 | 46.0954 | 16.9017 |
| Average difficulty-weighted imbalance | 101.2812 | 101.3850 | 38.6176 |
| Average peak daily minutes | 130.5263 | 130.7895 | 80.5263 |
| Constraint violations | 0 | 0 | 0 |
| Feasible scenarios | 20 | 20 | 20 |

## Optimization Summary

- Improved over baseline: 13
- Matched baseline: 7
- Worse than baseline: 0
- Feasible optimized scenarios: 20
- Evaluated candidates: 428
- Rejected candidates: 78
- Average optimization time: 4.1075 ms

## Scenario Results

| ID | Scenario | Baseline minutes | Intelligent minutes | Optimized minutes | Comparison |
|---|---|---:|---:|---:|---|
| E01 | Single assignment | 120 | 120 | 120 | Improved |
| E02 | Multiple deadlines | 390 | 390 | 390 | Improved |
| E03 | Mixed difficulty | 480 | 480 | 480 | Improved |
| E04 | Heavy workload | 1050 | 1050 | 1050 | Matched |
| E05 | Light workload | 180 | 180 | 180 | Improved |
| E06 | Insufficient availability | 60 | 60 | 60 | Matched |
| E07 | Occupied study time | 360 | 360 | 360 | Improved |
| E08 | Prerequisite chain | 390 | 390 | 390 | Improved |
| E09 | Multiple prerequisites | 390 | 390 | 390 | Improved |
| E10 | Missing prerequisite | 60 | 60 | 60 | Improved |
| E11 | Circular dependency | 60 | 60 | 60 | Matched |
| E12 | Overdue assignment | 90 | 90 | 90 | Improved |
| E13 | Completed assignments | 120 | 120 | 120 | Improved |
| E14 | Empty workload | 0 | 0 | 0 | Matched |
| E15 | Empty availability | 0 | 0 | 0 | Matched |
| E16 | Strict daily limit | 300 | 300 | 300 | Matched |
| E17 | Fragmented availability | 210 | 210 | 210 | Improved |
| E18 | Extended recovery breaks | 420 | 420 | 420 | Improved |
| E19 | Unequal daily availability | 480 | 480 | 480 | Improved |
| E20 | Complex academic week | 765 | 765 | 765 | Matched |

## Interpretation Notes

Improvement refers to the complete lexicographic objective ordering, not necessarily an improvement in every individual metric.

The evaluation uses synthetic scenarios. These results do not establish improvements in academic performance or student well-being.

Execution times are environment-dependent and should not be interpreted as universal device benchmarks.
