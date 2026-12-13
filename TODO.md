# To-do list

The work that follows the rank-3 notebook is tracked here. It is organised in three stages, to be
carried out in order. An item is checked (`[x]`) when it is finished and the checks of the repository
(`make test`) pass. The private LaTeX sources live in `tex/`, which is ignored by Git: nothing under
`tex/` is ever committed.

## Stage 1 — Notebooks and a small package

1. [x] A rank-3 notebook, documented in the style of the rank-2 notebook and written in general form
   (`notebook/nichols_dim_64_documented_sqg.ipynb`): type A3 at q = -1, dimension 64, generic parameters;
   the relations are proved to define the Nichols algebra; regular representation, Verma module, the
   closed form of `c(beta)` and the simple quotients; the rank-2 algebra is recomputed with the same
   functions.
2. [x] A rank-4 notebook in the same style (`notebook/nichols_dim_1024_documented_sqg.ipynb`): type A4 at
   q = -1, dimension 1024, parameters `q12`, `q23`, `q34`. The size required block matrices and sparse
   matrices; the relations are found by a search by multidegree; the closed form of `c(beta)` has ten
   factors; the rank-3 algebra is recomputed with the same functions.
3. [ ] The rank-3 notebook is reviewed (notation, wording, length) and compared with the rank-2 notebook: what
   is missing in one and present in the other (closed formulas, change of basis, ...).
4. [ ] The functions of the rank-2, rank-3 and rank-4 notebooks are compared and the shared ones are chosen.
   The starting point is the quick reference at the end of the rank-4 notebook. The signatures that
   differ are unified: `SQG_YAction`, `YMat`, `SQG_SpecializeAt` / `SQG_SpSpecialize`, `SQG_RelsOf`,
   `SQG_PBWBasis`, `SQG_gradedOK` / `SQG_GradedOK`, `SQG_SimpleHilbert` / `SQG_SimpleQuotient`, and the
   dense functions of the rank-3 notebook (`CoordMat`, `LeftMat(A, x, basis)`, `DerMat(A, i, basis, qm)`)
   against the block and sparse ones of the rank-4 notebook (`SQG_BlockBasis`, `ActionMat`,
   `LeftMat(A, PB, x)`, `DerMat(A, PB, i, qm)`).
5. [ ] The layout of the mini package is decided: a layer of `SQG_` functions that never call GBNP, a
   layer of GBNP-dependent functions, and the type-specific data (root vectors, relations, PBW data);
   its name; its place in the repository (for example `gap/lib/`).
6. [ ] The shared functions are moved into the package, and both notebooks load it instead of defining
   the functions again. The stored outputs stay valid (`make execute`, `make check-outputs`).
7. [ ] Tests of the package are written in GAP (dimension, Hilbert series, `c(beta)`, for rank 2 and
   rank 3) and run by `make test`.
8. [ ] The package is described in the README (how it is loaded from a notebook and from the command
   line).
9. [ ] Optional: more diagrams to validate the generality (other labels in rank 3, rank 2 at a root of
   unity of order 3, ...), each with its own checks.

## Stage 2 — Report on the notebook and on the library

1. [ ] The report on the rank-3 notebook: the algebra and its relations; the proof with skew
   derivations; the PBW basis and the unit determinant; the matrices; the Verma module and `c(beta)`;
   the simple quotients and the table of weights; results and running times.
2. [ ] The report on the library: the architecture (layers, the prefix `SQG_`, the record `A`, the
   type-specific data), the dependency on GBNP and the patch of `MkMonicNP`, and the design decisions
   (symbolic parameters, specialization, cross-checks).
3. [ ] The automation on GitHub: the path from a notebook to its `.g` file, the git hooks
   (`make hooks`), the CI workflow, the Docker image with pinned versions, the release checks
   (`make release-check`), and how a change flows (edit a notebook, commit, hooks, CI).
4. [ ] The testing strategy: what each level checks (scripts, notebooks, stored outputs, kernel) and the
   number of verification lines of each notebook.
5. [ ] The report on the rank-4 notebook: the organisation by blocks and sparse matrices, the incremental
   PBW normal forms, the search of the relations by multidegree, the cost of each parameter (3 parameters
   against 6), `c(beta)` with ten factors, and the running times.
6. [ ] The report is compiled in the Docker image (`make pdf`). Its source stays in `tex/`.

## Stage 3 — Formalism in the notes

1. [ ] The computations that the supervisor's notes (`tex/diagonal.tex`, local) ask for are listed,
   with the definitions and conventions that they use. Each one is matched with a function or a
   notebook cell: what is already computed and what is missing.
2. [ ] The missing computations are carried out in GAP (rank 2 and rank 3), in the notebooks or in the
   package, with verification lines.
3. [ ] `tex/hopf_diagonal_notes.tex` is extended with the formalism and the computations for rank 3
   (type A3 at q = -1), in the style of the rank-2 sections: the derivations by hand first, and the
   notebook only verifies them. The notation `\delta_{i,j}` is used, and the notes contain no code.
4. [ ] A report of its own is written for the notes (a separate `.tex` file in `tex/`) and compiled
   with `make pdf`.
5. [ ] Every statement of the notes that is verified by a notebook cites the section of the notebook.
