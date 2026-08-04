# Owly Storage Report

## Metadata

| Field | Value |
| --- | --- |
| Schema version | `1` |
| Generated at | `2026-01-01T00:00:00Z` |
| Owly version | `2.0.0` |
| Scanned path | `/Users/developer/Library` |

## Storage summary

| Classification | Logical size |
| --- | ---: |
| Total | 17.00 GiB |
| Recoverable | 5.00 GiB |
| Safe to clean | 5.00 GiB |
| Review | 8.25 GiB |
| Keep | 2.75 GiB |
| Unknown | 1.00 GiB |

## Health summary

| Field | Value |
| --- | ---: |
| Overall health | Needs Attention |
| Health score | 78 / 100 |
| Recognized nodes | 960 |
| Unknown nodes | 40 |
| Coverage | 96.00% |

## Application attribution

| Application | Total | Recoverable | Coverage |
| --- | ---: | ---: | ---: |
| Xcode | 8.00 GiB | 3.00 GiB | 100.00% |
| Docker Desktop | 5.00 GiB | 768.00 MiB | 100.00% |
| Google Chrome | 3.00 GiB | 1.25 GiB | 100.00% |

## Largest recoverable items

| Path | Application | Recommendation | Risk | Recoverable |
| --- | --- | --- | --- | ---: |
| `~/Library/Developer/Xcode/DerivedData/` | Xcode | Safe to Clean | Low | 3.00 GiB |
| `~/Library/Caches/Google/Chrome/` | Google Chrome | Safe to Clean | Low | 1.00 GiB |
| `~/Library/Containers/com.docker.docker/Data/build-cache/` | Docker Desktop | Safe to Clean | Low | 768.00 MiB |
| `~/Library/Application Support/Google/Chrome/Default/GPUCache/` | Google Chrome | Safe to Clean | Low | 256.00 MiB |

## Warnings

- 40 nodes totaling 1.00 GiB did not match a validated rule.
- Unknown data is excluded from recoverable storage.

This report is a read-only projection over completed analysis. It does not perform cleanup.
