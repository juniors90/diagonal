# Changelog

All notable changes to this project are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and the project
adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html). Every release must also be
reflected in `CITATION.cff` (`version` and `date-released`); `make release-check` verifies it.

## [Unreleased]

### Added

- **Rank-4 Nichols algebra of Cartan type A4 (dimension 1024).**
  - `notebook/nichols_dim_1024_documented_sqg.ipynb`: the rank-4 counterpart, over the
    rational function field $\mathbb{Q}(q_{12},q_{23},q_{34})$ (the entries between vertices
    that are not joined are fixed to $1$). The change of basis is computed block by block
    in the $\mathbb{Z}^4$-grading and the matrices are sparse. The fifteen defining relations
    are found by a search by multidegree and shown, with skew derivations, to define the
    Nichols algebra. It computes the regular representation, the Verma module, the closed
    form of $c(\beta)$ with ten factors, the simple quotients on a grid of 256 weights, and
    recomputes the rank-3 algebra with the same functions. The case $q_{13},q_{24},q_{14}\neq1$
    is checked at a numerical point.

## [1.0.0] - 2026-12-10

### Added

- **Rank-2 Nichols algebra of Cartan type A2 (dimension 8).**
  - `notebook/nichols_dim_8_documented.ipynb`: a documented computation over the rational
    function field $\mathbb{Q}(q_{12})$, with $q_{21}=-q_{12}^{-1}$. It constructs the
    Gröbner basis, determines the dimension and Hilbert series, verifies the PBW basis
    and its change-of-basis matrix, and computes the regular representation. It also
    constructs the matrices of the generators on the Verma module and computes the
    scalar $c(\beta)$ associated with $y_{\mathrm{top}}x_{\mathrm{top}}$.
  - `notebook/nichols_dim_8_documented_sqg.ipynb`: the same rank-2 example, organized
    in layers to separate the general computational tools from the GBNP-dependent
    routines. Functions independent of GBNP are identified by the prefix `SQG_`.

- **Rank-3 Nichols algebra of Cartan type A3 (dimension 64).**
  - `notebook/nichols_dim_64_documented_sqg.ipynb`: the rank-3 counterpart, over the
    rational function field $\mathbb{Q}(q_{12},q_{23},q_{13})$. It constructs the six
    positive root vectors and the defining relations, computes the Gröbner basis,
    dimension and Hilbert series, and verifies the PBW basis. It also establishes
    computationally that the algebra defined by the relations is the Nichols algebra,
    computes the regular representation and the Verma module matrices, and determines
    the scalar $c(\beta)$ and the corresponding simple quotient.

Both examples are treated at $q=-1$. Their dimensions are respectively
$2^3=8$ and $2^6=64$, corresponding to the three positive roots of $A_2$
and the six positive roots of $A_3$.