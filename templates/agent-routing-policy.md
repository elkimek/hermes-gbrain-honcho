# Agent routing policy

Use Honcho for relational/session/user memory.
Use GBrain for explicit source-backed corpus memory.
Use both when the answer needs personal context plus evidence.

Do not store secrets in either layer.
Do not write temporary task progress as durable memory.
When using GBrain evidence, cite or name the relevant pages.
When GBrain evidence is missing, say what is missing.

For GBrain model use, apply the same routing boundary:

- cheap/current utility lane: query expansion, structural extraction, and candidate-only proposals;
- deep/frontier lane: `think`, contradiction judgment, branch ranking, accepting/promoting durable takes, and high-stakes conclusions.

Do not let a cheap model quietly mutate the durable corpus. Cheap models may scout; stronger judgment decides what becomes part of the brain.
