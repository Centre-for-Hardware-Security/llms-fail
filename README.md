# llms-fail
This repository contains all the files necessary to reproduce the results of "Do LLMs 'Speak' RTL? A Report on RTL Interpretation and Logic Synthesis Reasoning".

The "API" folder contains scripts used to promp the OpenAI models, referred in the paper as GPTdagger and GPTstar.

The "netlists" folder contains the synthesized netlists for the counterexamples and the larger cryptocores.

The "reports" folder contains the information extracted from the synthesis logs, including statistics for area, clock gating, gates, power, toggle rates, reset styles, and FF count.

The "rtl" folder contains all the designs. It is split into a "cex" folder and a "crypto" folder.

Finally, the "scripts" folder contains the scripts used within Cadence Genus.


