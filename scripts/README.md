# GO-VIRAL scripts
This folder contains the operational scripts that drive and support the
GO-VIRAL workflow. The main execution path starts with start-pipeline.sh,
which collects user input and submits the run, and continues in pipeline.sh,
where the analysis stages are executed. Together, these scripts form the
runnable backbone of the pipeline in an HPC-oriented environment.

In addition to orchestration, this directory includes helper utilities for
preparing and transforming reference and result data.
genbank-to-lookup-table.py converts GenBank data into a lookup table used by
downstream steps, while make-output-file.py structures output data for
reporting and interpretation. As the project evolves, additional scripts can
be added here as focused, single-purpose tools that support reproducible
execution and maintenance of the pipeline.

```text
Copyright (C) 2025 Jasper Boom. All rights reserved.

Proprietary and confidential. Unauthorized use, copying, modification,
distribution, reverse engineering, disclosure, or creation of derivative
works is strictly prohibited without prior written permission from
Jasper Boom.
```