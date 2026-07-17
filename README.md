# VIC-OGGM / VIC-VAS Glacier-Hydrology Coupling Framework

This archive contains the MATLAB scripts used to bias-correct CMIP6 forcing,
run VIC with two glacier-evolution schemes (OGGM and VAS), route runoff,
analyze the simulations, and produce the associated figures.

Machine-specific locations and unpublished numeric inputs are intentionally
excluded. Executable scripts obtain paths from one configuration structure;
unresolved configuration defaults use the single form `<UPPER_SNAKE_CASE>`
and are defined only in [`config/paths.m`](config/paths.m). The same notation
is used in documentation to describe the expected directory layout.

## Configuration

`setup_project()` returns a `cfg` structure and adds the source and optional
`data/` directories to the MATLAB path. Environment variables take precedence
over the defaults in `config/paths.m`.

| Configuration field | Environment variable | Purpose |
|---|---|---|
| `cfg.data_root` | `CMIP6_DATA_ROOT` | CMIP6 model inputs, VIC work directories, and model outputs |
| `cfg.reference_data_root` | `CMIP6_REFERENCE_DATA_ROOT` | Observation and glacier-inventory inputs |
| `cfg.static_data_dir` | Derived from the project root | Repository-local static spatial inputs |
| `cfg.plot_data_dir` | `CMIP6_PLOT_DATA_DIR` | Intermediate MAT files used by plotting scripts |
| `cfg.cmfd_vic_file` | `CMIP6_CMFD_VIC_FILE` | Bias-corrected CMFD data used by VIC |
| `cfg.cmfd_vas_result_file` | Derived from `cfg.reference_data_root` | CMFD-driven VAS glacier-area result |
| `cfg.task_status_file` | `CMIP6_TASK_STATUS_FILE` | Shared task-pool MAT file |
| `cfg.vic_executable` | `CMIP6_VIC_EXECUTABLE` | VIC executable |
| `cfg.routing_executable` | `CMIP6_ROUTING_EXECUTABLE` | Routing executable |
| `cfg.routing_results_root` | `CMIP6_ROUTING_RESULTS_ROOT` | Root of OGGM and VAS routing results |
| `cfg.wcgi_glacier_file` | `CMIP6_WCGI_GLACIER_FILE` | WCGI glacier-inventory table |
| `cfg.rgi_area_file` | Derived from `cfg.reference_data_root` | RGI glacier-area MAT file |
| `cfg.oggm_grid_area_file` | Derived from `cfg.reference_data_root` | OGGM grid-area table |
| `cfg.streamflow_observations_file` | `CMIP6_STREAMFLOW_OBSERVATIONS_FILE` | Observed-streamflow MAT file |
| `cfg.streamflow_metadata_file` | `CMIP6_STREAMFLOW_METADATA_FILE` | Station and period metadata |
| `cfg.oggm_routing_results_dir` | Derived from `cfg.routing_results_root` | OGGM routing results |
| `cfg.vas_routing_results_dir` | Derived from `cfg.routing_results_root` | VAS routing results |
| `cfg.worker_id` | `CMIP6_WORKER_ID` | Optional anonymous worker label stored in task metadata |

The earlier unprefixed executable, glacier-file, and streamflow-file variables,
along with `CMIP6_TASKS_FILE`, remain accepted as compatibility fallbacks. A
hostname is never stored automatically; the default worker label is
`anonymous-worker`.

## Expected data layout

The model workflow expects the following external layout beneath
`cfg.data_root`:

```text
<DATA_ROOT>/
├── <GCM_NAME>/
│   ├── Data/<VARIABLE>/<SCENARIO>/*.mat
│   ├── OGGM/
│   └── VIC/<SCENARIO>/
├── VIC_DIR/<SCENARIO>/
├── Routing_DIR/<SCENARIO>/
└── PLOT-MAT/
```

The optional repository-local `data/` directory is intended for static spatial
inputs that are not distributed with this archive. Scripts refer to the
following public-facing names:

- `Grid.mat`, containing `G`;
- `G_7_new.mat`, containing `G_7`;
- `Grid_area.txt`, containing or representing `BasinGridArea`;
- VIC soil, vegetation, snow-band, and global-parameter templates;
- glacier-distribution and parameter MAT files required by the selected
  coupling scheme.

The original data files and large model outputs are not included. If the local
filenames differ, map them in `config/paths.m` or update the corresponding
documented input statement without embedding an absolute workstation path.

## Main workflow

`MAIN_Task.m` initializes a process-based parallel pool, creates the requested
task list, and executes pending tasks. It writes model outputs and must not be
used as a syntax-only test.

An explicit task setup is equivalent to:

```matlab
cfg = setup_project();
status_file = require_configured_path(cfg.task_status_file, 'task_status_file');
task('init', {'DBC', 'VIC_OGGM', 'Routing'}, status_file);

while run_task(status_file)
end
```

Supported task names are `DBC`, `VIC_OGGM`, `VIC_VAS`, and `Routing`. The VIC
and routing stages generate and execute Windows batch files; configure their
executables explicitly. Analysis and plotting code uses `fullfile` and does not
depend on a mapped drive letter.

## Analysis and plotting

The files in `Analysis_Scripts/` and `Plot/` are sectioned MATLAB scripts.
Keep the archive root on the MATLAB path (or use it as the current folder)
before running a later section independently. Each plotting section then
reinitializes its own configuration. Publication-only numeric arrays that are
not included in the archive are initialized with `NaN` and followed by an
explicit error; replace them with data loaded from an appropriate public or
authorized source before plotting.

The 30-year moving seasonal-runoff plots expect time-series files named
`R_season_<SCENARIO>.mat` beside the corresponding `R_year_<SCENARIO>.mat`
files in the OGGM or VAS plot-data directory. These are external preprocessing
products. Section 3 of `Analysis_Scripts/VIC_Analysis.m` instead writes
period-summary seasonal products beneath `VAS/Seasonal`; those summaries are
not interchangeable with the time-series inputs.

Combined plotting scripts write repository-local tables and figures beneath
their own `data/` and `fig/` directories. Other legacy plotting sections retain
their documented output filenames.

## Software and external dependencies

- MATLAB R2024a or newer is required by the interleaved local functions in the
  sectioned analysis scripts; the archive was statically checked with R2025a.
- Parallel Computing Toolbox is required for the distributed VIC workflow.
- Statistics and Machine Learning Toolbox is required by functions such as
  `prctile` in the analysis scripts.
- VIC and the routing model are separate executables and are not distributed
  here.
- `slanCL`, `nclCM`, and the optional `m_map` plotting functions are external
  visualization dependencies and are not included.

`DBC_Fun/test_DBC.m` is the production daily bias-correction implementation,
not an automated test. The archive does not include a data-backed test suite;
validate with isolated copies of the required inputs before launching the full
workflow.

## Project structure

```text
Archive/
├── setup_project.m
├── MAIN_Task.m
├── config/
│   ├── paths.m
│   ├── parse_vic_directory.m
│   └── require_configured_path.m
├── Task/                 # Task initialization, locking, and execution
├── DBC_Fun/              # Daily bias correction for CMIP6 forcing
├── VIC_Fun/              # VIC execution, runoff partitioning, and coupling
├── OGGM/                 # OGGM output processing and grid allocation
├── Analysis_Scripts/     # Meteorological and runoff diagnostics
└── Plot/                 # Figure scripts and shared plotting utilities
```
