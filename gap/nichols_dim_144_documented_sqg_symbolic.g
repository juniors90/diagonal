#############################################################################
##
##  GENERATED FILE - DO NOT EDIT BY HAND.
##  Source notebook: notebook/nichols_dim_144_documented_sqg_symbolic.ipynb
##  The file is regenerated with `make gap` (scripts/nb2g.py).
##
#############################################################################

#############################################################################
##  [cell 1, markdown]
##
## # A rank-2 Nichols algebra of unidentified type $\mathrm{ufo}(7)$, dimension 144 — its simple modules against a published classification, with the parameter $q_{12}$ symbolic (GAP + GBNP)
##
## This notebook is the **benchmark** of the rank-3 and rank-4 notebooks. The same machinery (regular representation of $\mathcal B(V)$ in a PBW basis, Verma module, the scalar $c(\beta)$ of the top vector,
## the simple quotient $\mathsf L(\beta)$) is applied to a Nichols algebra for which the answer is **published**: Andruskiewitsch, Angiono, Mejía and Renz, *Simple modules of the quantum double of the Nichols algebra
## of unidentified diagonal type $\mathrm{ufo}(7)$* (arXiv:1608.06395, cited below as [AAMR]) classify all finite-dimensional simple modules of the Drinfeld double of $\mathcal B(V)\#\Bbbk\Lambda$ for the braided vector space $V$ of §1.
## [AAMR] give the dimension of every simple module (their Table 1: 47 families), the Shapovalov determinant Ш (their formula (10)), and the number of simple modules of each dimension for one particular double (their Example 3.39 and Table 6).
##
## Nothing from [AAMR] is used to *compute*. Their results enter only as **targets**; what is taken from the literature as **input** is the presentation of $\mathcal B(V)$ (relations and PBW basis, [AAMR, (5), (13)], due to Angiono), and the notebook re-derives it:
##
## | statement | where it comes from | status in this notebook |
## |---|---|---|
## | relations (5), PBW basis (13), $\dim\mathcal B(V)=144$ | Angiono [A4]; [AAMR, §0, §1.1] | **input, re-checked:** the minimal relations are found by a search (§9), the Gröbner basis gives $\dim=144$ (§9), the PBW elements form a basis (§10), and $T(V)/I=\mathcal B(V)$ is proved by skew derivations (§11) |
## | the Verma module $M(\lambda)$, $\mathsf L(\lambda)=M(\lambda)/N(\lambda)$ | [AAMR, §0.3] | **dictionary derived** in §13 and the module relations checked as matrices |
## | Shapovalov determinant Ш (10), Table 1, column $\varphi$, Table 6 | [AAMR] | **targets**, compared with the computation in §15–§17 |
##
## **The free parameter — this is the symbolic version.** Only $q_{12}$ is free ($q_{12}q_{21}=\zeta^{11}$ is fixed). In the companion notebook `nichols_dim_144_documented_sqg.ipynb` it takes numerical values.
## **Here $q_{12}$ is an indeterminate**: every computation is carried out in the field $F=\mathbb Q(\zeta_{12})(q_{12})$ of rational functions (GAP: `Indeterminate(CF(12), "q12")`), so an equality that is checked is an equality of rational functions of $q_{12}$ and no value is chosen.
## The weights $\kappa$ of the modules remain **numerical** (a $13\times9$ grid for the identity of polynomials of §15, the 47 representatives of the families and the 144 weights of [AAMR]): the results of [AAMR] (Table 1, Ш) are statements about weights, and they do not involve $q_{12}$ at all.
## The ranks that give $\dim\mathsf L(\lambda)$ are then ranks over $F$, that is, the dimensions for generic $q_{12}$.
## The companion notebook `nichols_dim_144_documented_sqg_symbolic.ipynb` does the same computation with $q_{12}$ an **indeterminate**.
##
## The notebook does the following:
##
## 1. §5–8 sets up GBNP and the general tools (the same functions as in the rank-4 notebook), the braiding, the five root vectors and the three defining relations;
## 2. §9 computes a Gröbner basis, the dimension, the Hilbert series and shows by a search that the three relations are the minimal ones (up to degree 14);
## 3. §10–11 build the PBW basis, its block change of basis, and **prove by computation that the algebra defined by the relations is exactly $\mathcal B(V)$** (skew derivations);
## 4. §12 gives the sparse matrices of left multiplication by $x_1,x_2$ and checks them;
## 5. §13 builds the Verma module (matrices $y_i$, $K_i$) and the **dictionary with [AAMR]**: their weight $\lambda=(\lambda_1,\lambda_2)$ is the scalar $\kappa=(\kappa_1,\kappa_2)$ by which $K_1,K_2$ act on the top vector;
## 6. §14 specializes the symbolic matrices at numerical values of $q_{12}$ and compares them with an independent numerical computation (the one of the companion notebook), and checks which denominators occur;
## 7. §15 computes $c(\beta)$ and proves, as an identity of polynomials in $\kappa$ with coefficients in $F$, that it is $C_0\,q_{12}^{-26}\,\kappa_1^{12}\kappa_2^{8}\,$Ш with Ш **exactly as printed in [AAMR]** ($C_0$ a number, found exactly);
## 8. §16 computes $\dim\mathsf L(\lambda)$, the maximal degree and the family $\varphi$ for the 47 families and compares with Table 1;
## 9. §17 does the same for all 144 weights $(\lambda_1,\lambda_2)\in\mu_{12}^2$ and compares with Table 6;
## 10. §18 lists what has and has not been checked; §19 explains how to adapt the notebook.
#############################################################################

#############################################################################
##  [cell 2, markdown]
##
## ## 1. The braided vector space
##
## Let $\zeta$ be a primitive 12th root of unity (in GAP, `E(12)`) and let $V$ be a braided vector space of **diagonal type** with basis $x_1,x_2$ and braiding
## $$c(x_i\otimes x_j)=q_{ij}\,x_j\otimes x_i ,\qquad
## (q_{ij})=\begin{pmatrix}\zeta^{4} & q_{12}\\ q_{21} & -1\end{pmatrix},\qquad q_{12}q_{21}=\zeta^{11}.$$
## So $q_{11}=\zeta^4$ is a primitive **cube** root of unity, $q_{22}=-1$, and $q_{12}$ is a free nonzero parameter ($q_{21}=\zeta^{11}q_{12}^{-1}$).
##
## **Generalized Dynkin diagram** (Heckenberger): two vertices labelled $q_{11}=\zeta^4$ and $q_{22}=-1$, joined by an edge labelled $q_{12}q_{21}=\zeta^{11}$.
## ```
##    zeta^4        zeta^11        -1        vertex labels: q11 = zeta^4, q22 = -1
##      o-------------------------o          edge label:    q12*q21 = zeta^11
##      1                         2
## ```
##
## **The Drinfeld double.** [AAMR] realize $V$ over an abelian group $\Lambda$ with elements $g_1,g_2\in\Lambda$ and characters $\sigma_1,\sigma_2\in\widehat\Lambda$ such that $q_{ij}=\sigma_j(g_i)$, put $\Gamma=\Lambda\times\widehat\Lambda$ and study the simple modules of the double
## $\mathcal U=D(\mathcal B(V)\#\Bbbk\Lambda)$, generated by $E_i,F_i$ and $\Gamma$. The simple modules are parametrized by the characters $\lambda\in\widehat\Gamma$, and the numbers $\lambda_i=\lambda(g_i\sigma_i)$, $i=1,2$, decide everything (§13).
#############################################################################

#############################################################################
##  [cell 3, markdown]
##
## ## 2. Name of this Nichols algebra
##
## * **Unidentified type, $\mathrm{ufo}(7)$.** $\mathcal B(V)$ is finite-dimensional ([AAMR] cite Heckenberger's classification of arithmetic root systems, Table 1, row 7) and it is the smallest Nichols algebra of *unidentified* diagonal type:
##   it is not of Cartan, super or modular type, so it does not come from a Lie algebra or superalgebra and there is no quantum-group formula to fall back on. This is what makes it a test: the code is general, the answer is published.
## * $\dim\mathcal B(V)=2^4\cdot3^2=144$ (the product of the heights of the five root vectors, §3).
## * The dimension and the Hilbert series do **not** depend on $q_{12}$: braidings with the same $q_{ii}$ and the same $q_{ij}q_{ji}$ are twist-equivalent. The *matrices* depend on it; §14 recomputes them at several values.
#############################################################################

#############################################################################
##  [cell 4, markdown]
##
## ## 3. Structure
##
## * **Positive roots** (five), in a *convex order* (the order of the PBW basis (14) of [AAMR]), with the braided commutator $\mathrm{ad}_c(x)(y)=xy-\chi(\deg x,\deg y)\,yx$, $\chi(a,b)=\prod_{i,j}q_{ij}^{a_ib_j}$:
##
## | root $\beta$ | multidegree | root vector $x_\beta$ | height $h_\beta$ (order of $q_{\beta\beta}$) |
## |---|---|---|---|
## | $\alpha_1$ | $(1,0)$ | $x_1\;(=E_1)$ | $3$ |
## | $2\alpha_1+\alpha_2$ | $(2,1)$ | $x_{112}=\mathrm{ad}_c(x_1)(x_{12})$ | $3$ |
## | $3\alpha_1+2\alpha_2$ | $(3,2)$ | $x_{11212}=\mathrm{ad}_c(x_{112})(x_{12})$ | $2$ |
## | $\alpha_1+\alpha_2$ | $(1,1)$ | $x_{12}=\mathrm{ad}_c(x_1)(x_2)$ | $4$ |
## | $\alpha_2$ | $(0,1)$ | $x_2\;(=E_2)$ | $2$ |
##
##   The heights are the orders of $q_{\beta\beta}=\chi(\beta,\beta)$ (§8 computes them): $x_\beta^{h_\beta}=0$, and these are the exponents in $E_1^3=E_{112}^3=E_{11212}^2=E_{12}^4=E_2^2=0$.
## * **Defining relations** (three, [AAMR, (5)]; they are *found* in §9 and *proved* sufficient in §11):
##
## | relation | multidegree |
## |---|---|
## | $x_1^3=0$ | $(3,0)$ |
## | $x_2^2=0$ | $(0,2)$ |
## | $x_{11212}\,x_{12}=\zeta^{10}q_{12}\,x_{12}\,x_{11212}$, i.e. $\mathrm{ad}_c(x_{11212})(x_{12})=0$ | $(4,3)$ |
##
##   (The relation printed as $E_1^2=0$ in [AAMR, (5)] is a misprint for $E_1^3=0$: see §8.)
## * **PBW basis** (decreasing convex order; this is (13) of [AAMR]):
##   $$x_2^{a_2}\,x_{12}^{a_{12}}\,x_{11212}^{a_{11212}}\,x_{112}^{a_{112}}\,x_1^{a_1},\qquad a_2,a_{11212}\in\{0,1\},\ a_{12}\in\{0,..,3\},\ a_{112},a_1\in\{0,1,2\}\quad(144\text{ elements}).$$
## * **Hilbert series** $(1+t+t^2)(1+t^3+t^6)(1+t^5)(1+t^2+t^4+t^6)(1+t)=1+2t+3t^2+4t^3+5t^4+7t^5+9t^6+11t^7+12t^8+\cdots+t^{20}$ (palindromic):
##   the top degree is $20$, spanned by $x_2\,x_{12}^3\,x_{11212}\,x_{112}^2\,x_1^2$ of multidegree $(12,8)$.
## * $\mathbb Z^2$-grading: $\deg x_1=\varepsilon_1=(1,0)$, $\deg x_2=\varepsilon_2=(0,1)$.
#############################################################################

#############################################################################
##  [cell 5, markdown]
##
## ## 4. Conventions for the matrices
##
## The PBW elements are listed in the order of **increasing total degree, then multidegree, then exponent vector** $(e_1,\dots,e_5)$ (lexicographic, exponents of $x_1,x_{112},x_{11212},x_{12},x_2$ in this order):
## the first one is $1$ and the last one (number 144) is the top element $x_2\,x_{12}^3\,x_{11212}\,x_{112}^2\,x_1^2$.
## The matrix $L_x$ of left multiplication by $x$ acts on **column** coordinate vectors: column $j$ of $L_x$ is the coordinate vector of $x\cdot e_j$.
##
## * **Blocks.** The basis vectors are grouped by multidegree. The change of basis $P$ between the normal monomials and the PBW elements, and its inverse, are lists of blocks (one per multidegree: 47 blocks of size at most $8$, §10).
## * **Sparse matrices.** A matrix is a record `rec( n, cols )`; `cols[j] = [ rows, vals ]` lists the nonzero entries of column $j$ (rows in increasing order). A column is also used as a sparse vector. Every function that works with matrices
##   takes the *operations* `ops` as an argument (§6), so the very same formulas serve for polynomials and for sparse matrices.
##
## In the code, $q_{ij}$ is `qm[i][j]`, $\zeta$ is `zeta`, and the generators are the GBNP letters `1`, `2` (printed `x1`, `x2`).
#############################################################################

#############################################################################
##  [cell 6, markdown]
##
## ## 5. Setup: GBNP and a small patch
##
## **Loading.** `LoadPackage("GBNP")` loads the non-commutative Gröbner basis package.
##
## **The patch.** GBNP normalizes polynomials by dividing the *list of coefficients* by its first entry (`pol[2] / pol[2][1]` inside `MkMonicNP`); GAP defines
## "list divided by scalar" only for numbers, so with coefficients that are rational functions GBNP stops with *"no method found for `/`"*.
## Multiplying by the inverse (`pol[2] * pol[2][1]^-1`) is the same operation and works over any field. In this notebook the coefficients are rational functions of $q_{12}$, so the patch is **needed**.
#############################################################################

# --- [cell 7, code] ---
# Wider output, because entries such as -q12^-2 are wider than plain numbers.
SizeScreen([ 4096, 4096 ]);

# --- [cell 8, code] ---
# Load the non-commutative Groebner basis package.
if LoadPackage("GBNP") <> true then
    Error("The GAP package GBNP is not installed.");
fi;

# --- [cell 9, code] ---
# Patch: normalize a polynomial with  list * c^-1  instead of  list / c  (see the text above).
if IsBoundGlobal("MkMonicNP") then
    MakeReadWriteGlobal("MkMonicNP");
    UnbindGlobal("MkMonicNP");
fi;

# --- [cell 10, code] ---
BindGlobal("MkMonicNP", function(pol)
    if pol = [ [], [] ] then
        return pol;                                  # zero polynomial
    fi;
    if IsOne(pol[2][1]) then
        return pol;                                  # already monic
    fi;
    return [ pol[1], pol[2] * pol[2][1]^-1 ];        # divide by the first coefficient
end);;

# --- [cell 11, code] ---
# A tiny helper that prints a check and stops if it fails.
Verify := function(description, condition)
    Print("  ", description, ": ", condition, "\n");
    if condition <> true then
        Error("check failed: ", description);
    fi;
end;;

# --- [cell 12, code] ---
# Pretty-printing: generator 1 is shown as x1, generator 2 as x2.
GBNP.ConfigPrint("x1", "x2");;

#############################################################################
##  [cell 13, markdown]
##
## ## 6. General tools (they do not depend on GBNP, nor on the rank)
##
## The functions of this section carry the prefix `SQG_`: they use only GAP, never a GBNP function, and they take the braiding matrix `qm` as an argument,
## so they work for any number of generators. They are the tools of the rank-4 notebook, **unchanged** (the cells are copied from it), except that the specialization functions are not needed here:
## all the entries of this notebook are numbers of $\mathbb Q(\zeta_{12})$, not rational functions.
##
## **Polynomials.** A non-commutative polynomial is a pair `[ monomials, coefficients ]`; a monomial is a list of generator indices (`[1,2]` is $x_1x_2$, and `[]` is the identity).
## `SQG_MulPoly` is the distributive product (concatenation of words, product of coefficients; no relation is applied), `SQG_AddPoly(p, r, c)` is $p+c\,r$,
## `SQG_Gen(i)` is the generator $x_i$, and `SQG_Product(list)` multiplies a list of polynomials from left to right.
#############################################################################

# --- [cell 14, code] ---
# Product of two non-commutative polynomials p * r in GBNP format (words are concatenated; no relation is applied).
SQG_MulPoly := function(p, r)
    local mons, cfs, i, j;
    mons := [];  cfs := [];
    for i in [1..Length(p[1])] do
        for j in [1..Length(r[1])] do
            Add(mons, Concatenation(p[1][i], r[1][j]));
            Add(cfs,  p[2][i] * r[2][j]);
        od;
    od;
    return [ mons, cfs ];
end;;

# --- [cell 15, code] ---
# p + c * r  (c a scalar).
SQG_AddPoly := function(p, r, c)
    return [ Concatenation(p[1], r[1]), Concatenation(p[2], List(r[2], z -> c * z)) ];
end;;

# --- [cell 16, code] ---
# The generator x_i as a polynomial, and the product of a list of polynomials (left to right).
SQG_Gen := i -> [ [ [i] ], [ 1 ] ];;

# --- [cell 17, code] ---
SQG_Product := function(list)
    local result, p;
    result := [ [ [] ], [ 1 ] ];                    # the identity
    for p in list do
        result := SQG_MulPoly(result, p);
    od;
    return result;
end;;

# --- [cell 18, code] ---
# Example: x1 x2 - 3 x2 x1 .
x1 := SQG_Gen(1);;  x2 := SQG_Gen(2);;
p  := SQG_AddPoly(SQG_MulPoly(x1, x2), SQG_MulPoly(x2, x1), -3);;
PrintNP(p);

#############################################################################
##  [cell 19, markdown]
##
## **Braiding and braided commutators.** `SQG_BraidingFromDiagram(d, edge, upper)` builds the matrix $(q_{ij})$ from the data of the diagram:
## `d[i]` is $q_{ii}$, `edge[i][j]` (for $i<j$) is the edge label $q_{ij}q_{ji}$, and `upper[i][j]` (for $i<j$) is the entry $q_{ij}$ that is chosen (an indeterminate or a number);
## then $q_{ji}=\mathrm{edge}_{ij}/q_{ij}$. `SQG_Chi(qm, a, b)` is $\chi(a,b)=\prod_{i,j}q_{ij}^{a_ib_j}$ for multidegrees $a,b$.
#############################################################################

# --- [cell 20, code] ---
# The braiding matrix (q_ij) from the generalized Dynkin diagram (at least two vertices).
#   d     : the vertex labels q_ii.
#   edge  : edge[i][j] = q_ij * q_ji  for i < j.
#   upper : upper[i][j] = q_ij        for i < j  (an indeterminate or a number); then q_ji = edge[i][j] / q_ij.
SQG_BraidingFromDiagram := function(d, edge, upper)
    local n, qm, i, j;
    n  := Length(d);
    qm := List([1..n], i -> List([1..n], j -> 0 * upper[1][2]));
    for i in [1..n] do
        qm[i][i] := d[i];
        for j in [i+1..n] do
            qm[i][j] := upper[i][j];
            qm[j][i] := edge[i][j] / upper[i][j];
        od;
    od;
    return qm;
end;;

# --- [cell 21, code] ---
# chi(a,b) = prod_{i,j} q_ij^(a_i b_j) for the multidegrees a and b.
SQG_Chi := function(qm, a, b)
    local result, i, j;
    result := One(qm[1][1]);
    for i in [1..Length(qm)] do
        for j in [1..Length(qm)] do
            result := result * qm[i][j]^(a[i] * b[j]);
        od;
    od;
    return result;
end;;

#############################################################################
##  [cell 22, markdown]
##
## The same formulas are needed twice: for **polynomials** (to define the algebra) and for **matrices** (to check that the operators $L_x$, $Y_i$ satisfy the same relations).
## To write them only once, the operations are passed as a record `ops` with a product `ops.mul(a, b)` and a combination `ops.add(a, b, c)` $=a+c\,b$:
## `SQG_PolyOps` is the one of polynomials and `SQG_SpOps` (defined below) the one of sparse matrices.
## `SQG_AdCBy(ops, qm, x, a, y, b)` is the braided commutator $xy-\chi(a,b)\,yx$, and `SQG_AdC` is its version for polynomials.
#############################################################################

# --- [cell 23, code] ---
# The operations on polynomials:  mul(a, b) = a*b   and   add(a, b, c) = a + c*b.
SQG_PolyOps := rec( mul := SQG_MulPoly,
                    add := SQG_AddPoly );;

# --- [cell 24, code] ---
# Braided commutator x*y - chi(a,b) y*x of two elements of multidegrees a and b.
SQG_AdCBy := function(ops, qm, x, a, y, b)
    return ops.add(ops.mul(x, y), ops.mul(y, x), -SQG_Chi(qm, a, b));
end;;

# --- [cell 25, code] ---
# The version for polynomials.
SQG_AdC := function(qm, x, a, y, b)
    return SQG_AdCBy(SQG_PolyOps, qm, x, a, y, b);
end;;

#############################################################################
##  [cell 26, markdown]
##
## **Skew derivations.** The Nichols algebra is $T(V)/\mathcal J$, where $\mathcal J$ is the largest ideal such that $\partial_i(\mathcal J)\subseteq\mathcal J$ for the skew derivations
## $\partial_1,\dots,\partial_n$ (with $\partial_i(x_j)=\delta_{i,j}$):
## $$\partial_i(xy)=x\,\partial_i(y)+\partial_i(x)\,(g_i\cdot y),\qquad g_i\cdot x_j=q_{ij}\,x_j .$$
## On a monomial $a_1\cdots a_m$ this gives $\partial_i(a_1\cdots a_m)=\sum_{k:\ a_k=i} a_1\cdots a_{k-1}\ \big(\prod_{l>k}q_{i,a_l}\big)\ a_{k+1}\cdots a_m$ (the letter $a_k$ is removed).
## `SQG_RelationDegree(r, n)` returns the multidegree of a polynomial if all its monomials have the same one (and `fail` otherwise).
#############################################################################

# --- [cell 27, code] ---
# Skew derivation d_i of a polynomial p, for the braiding matrix qm  (formula in the text above).
SQG_SkewDer := function(i, p, qm)
    local mons, cfs, m, k, w, s;
    mons := [];  cfs := [];
    for m in [1..Length(p[1])] do
        w := p[1][m];
        for k in [1..Length(w)] do
            if w[k] = i then
                # g_i acts on the letters to the right of position k by the scalar prod q_{i,a_l}
                s := Product(w{[k+1..Length(w)]}, j -> qm[i][j]);
                Add(mons, Concatenation(w{[1..k-1]}, w{[k+1..Length(w)]}));       # the letter a_k is deleted
                Add(cfs,  p[2][m] * s);
            fi;
        od;
    od;
    if mons = [] then
        return [ [], [] ];
    fi;
    return [ mons, cfs ];
end;;

# --- [cell 28, code] ---
# Multidegree of a word, and of a polynomial whose monomials all have the same one (fail otherwise).
SQG_MultiDegree := function(w, n)
    return List([1..n], i -> Number(w, a -> a = i));
end;;

# --- [cell 29, code] ---
SQG_RelationDegree := function(r, n)
    local degrees;
    degrees := Set(List(r[1], w -> SQG_MultiDegree(w, n)));
    if Length(degrees) = 1 then
        return degrees[1];
    fi;
    return fail;
end;;

#############################################################################
##  [cell 30, markdown]
##
## **Cancelling fractions.** With rational-function coefficients GAP does not always cancel common factors, so the matrix functions below apply `SQG_Cancel(f)` (numerator and denominator divided by their gcd) to the entries they return.
## Here the entries are rational functions of $q_{12}$ and the cancellation is needed.
#############################################################################

# --- [cell 31, code] ---
# A rational function in lowest terms (numerator and denominator divided by their gcd).
SQG_Cancel := function(f)
    local num, den, g;
    if not IsRationalFunction(f) then
        return f;
    fi;
    num := NumeratorOfRationalFunction(f);
    den := DenominatorOfRationalFunction(f);
    if IsZero(num) then
        return Zero(f);
    fi;
    g := Gcd(num, den);
    return NumeratorOfRationalFunction(num / g) / NumeratorOfRationalFunction(den / g);
end;;

#############################################################################
##  [cell 32, markdown]
##
## **Sparse matrices.** The matrices of this notebook are small ($144\times144$) and have very few nonzero entries (282 for $L_{x_1}$ and 72 for $L_{x_2}$, out of $20736$), but the same sparse format as in the rank-4 notebook is used: it is faster,
## and it is what makes the functions reusable for larger algebras. A **sparse matrix** is a record `rec( n := size, cols := [ ... ] )` where `cols[j] = [ rows, vals ]` lists the nonzero entries of column $j$, with the rows in increasing order
## (a *column* is also a sparse vector).
##
## * `SQG_SpMul(a, b)`, `SQG_SpAdd(a, b, c)` $=a+c\,b$ and `SQG_SpOps` $=$ `rec(mul, add)`: the product, the combination and the operations record, so that `SQG_AdCBy`, `SQG_RootVectorsBy`, `SQG_RelsBy` (§8) work with sparse matrices exactly as with polynomials.
##   The entries that cancel are never stored.
## * `SQG_SpApply(M, v)` applies a matrix to a sparse vector; `SQG_SpIdentity`, `SQG_SpDiagonal`, `SQG_SpMap(M, f)` (apply `f` to each entry), `SQG_SpNnz` (number of nonzero entries), `SQG_SpIsZero`,
##   `SQG_SpGradedOK(M, d, degs)` (homogeneity of degree $d$), `SQG_SpBlock(M, rows, cols, zero)` (a dense submatrix) and `SQG_SpShow(M)` (prints the nonzero entries).
#############################################################################

# --- [cell 33, code] ---
# Linear combination  sum_t coefs[t] * columns[t]  of sparse columns [rows, vals]; acc is a work list (empty on entry and on exit).
SQG_SpCombine := function(coefs, columns, acc)
    local touched, t, c, col, k, i, rows, vals;
    touched := [];
    for t in [1..Length(coefs)] do
        c := coefs[t];  col := columns[t];
        for k in [1..Length(col[1])] do
            i := col[1][k];
            if IsBound(acc[i]) then
                acc[i] := acc[i] + c * col[2][k];
            else
                acc[i] := c * col[2][k];
                Add(touched, i);
            fi;
        od;
    od;
    Sort(touched);
    rows := [];  vals := [];
    for i in touched do
        if not IsZero(acc[i]) then
            Add(rows, i);  Add(vals, acc[i]);
        fi;
        Unbind(acc[i]);
    od;
    return [ rows, vals ];
end;;

# --- [cell 34, code] ---
# Product a*b: column j of the result is a applied to column j of b.
SQG_SpMul := function(a, b)
    local acc;
    acc := [];
    return rec( n := a.n, cols := List(b.cols, col -> SQG_SpCombine(col[2], List(col[1], k -> a.cols[k]), acc)) );
end;;

# --- [cell 35, code] ---
# a + c*b  (c a scalar).
SQG_SpAdd := function(a, b, c)
    local acc;
    acc := [];
    return rec( n := a.n, cols := List([1..a.n], j -> SQG_SpCombine([ 1, c ], [ a.cols[j], b.cols[j] ], acc)) );
end;;

# --- [cell 36, code] ---
# The operations on sparse matrices (the counterpart of SQG_PolyOps).
SQG_SpOps := rec( mul := SQG_SpMul,
                  add := SQG_SpAdd );;

# --- [cell 37, code] ---
# M applied to a sparse vector v = [rows, vals].
SQG_SpApply := function(M, v)
    return SQG_SpCombine(v[2], List(v[1], k -> M.cols[k]), []);
end;;

# --- [cell 38, code] ---
SQG_SpIdentity := function(n, one)
    return rec( n := n, cols := List([1..n], j -> [ [ j ], [ one ] ]) );
end;;

# --- [cell 39, code] ---
SQG_SpDiagonal := function(vals)
    return rec( n := Length(vals), cols := List([1..Length(vals)], j -> [ [ j ], [ vals[j] ] ]) );
end;;

# --- [cell 40, code] ---
# f applied to every nonzero entry (the entries that become zero are dropped).
SQG_SpMap := function(M, f)
    return rec( n := M.n, cols := List(M.cols, function(col)
        local vals, keep;
        vals := List(col[2], f);
        keep := Filtered([1..Length(vals)], t -> not IsZero(vals[t]));
        return [ col[1]{keep}, vals{keep} ];
    end) );
end;;

# --- [cell 41, code] ---
SQG_SpNnz    := M -> Sum(M.cols, col -> Length(col[1]));;
SQG_SpIsZero := M -> ForAll(M.cols, col -> Length(col[1]) = 0);;

# --- [cell 42, code] ---
# M is homogeneous of degree d: the entry (i,j) is nonzero only if degs[i] = degs[j] + d.
SQG_SpGradedOK := function(M, d, degs)
    local j, i;
    for j in [1..M.n] do
        for i in M.cols[j][1] do
            if degs[i] <> degs[j] + d then
                return false;
            fi;
        od;
    od;
    return true;
end;;

# --- [cell 43, code] ---
# The dense submatrix with rows rowIdx and columns colIdx (zero is the zero of the coefficient field).
SQG_SpBlock := function(M, rowIdx, colIdx, zero)
    local B, a, b, t;
    B := List(rowIdx, i -> ListWithIdenticalEntries(Length(colIdx), zero));
    for b in [1..Length(colIdx)] do
        for t in [1..Length(M.cols[colIdx[b]][1])] do
            a := Position(rowIdx, M.cols[colIdx[b]][1][t]);
            if a <> fail then
                B[a][b] := M.cols[colIdx[b]][2][t];
            fi;
        od;
    od;
    return B;
end;;

# --- [cell 44, code] ---
# Print the nonzero entries as  (row,column) = value.
SQG_SpShow := function(M)
    local j, t;
    for j in [1..M.n] do
        for t in [1..Length(M.cols[j][1])] do
            Print("  (", M.cols[j][1][t], ",", j, ") = ", M.cols[j][2][t], "\n");
        od;
    od;
end;;

# --- [cell 45, code] ---
# Conversions from and to dense matrices (for small examples and tests).
SQG_SpFromDense := function(D)
    local n;
    n := Length(D);
    return rec( n := n, cols := List([1..n], function(j)
        local rows;
        rows := Filtered([1..n], i -> not IsZero(D[i][j]));
        return [ rows, List(rows, i -> D[i][j]) ];
    end) );
end;;

# --- [cell 46, code] ---
SQG_SpToDense := function(M, zero)
    local D, j, t;
    D := List([1..M.n], i -> ListWithIdenticalEntries(M.n, zero));
    for j in [1..M.n] do
        for t in [1..Length(M.cols[j][1])] do
            D[M.cols[j][1][t]][j] := M.cols[j][2][t];
        od;
    od;
    return D;
end;;

# --- [cell 47, code] ---
# Test of the sparse arithmetic against the dense one (two small matrices with symbolic entries).
tq   := Indeterminate(Rationals, "t");;
tD1  := [ [ 1, 0, tq, 0 ], [ 0, 0, 3, 0 ], [ 4, 0, 0, tq^-1 ], [ 0, 6, 0, 0 ] ];;
tD2  := [ [ 0, 7, 0, 0 ], [ 1, 0, 0, tq ], [ 0, 0, 0, 0 ], [ 3, 0, 0, 4 ] ];;
tS1  := SQG_SpFromDense(tD1);;  
tS2 := SQG_SpFromDense(tD2);;

# --- [cell 48, code] ---
Verify("sparse product = dense product",
       IsZero(SQG_SpToDense(SQG_SpMul(tS1, tS2), 0 * tq) - tD1 * tD2));
Verify("sparse combination a + c b = dense one",
       IsZero(SQG_SpToDense(SQG_SpAdd(tS1, tS2, -tq), 0 * tq) - (tD1 - tq * tD2)));

# --- [cell 49, code] ---
tv := SQG_SpApply(tS1, [ [ 1, 3 ], [ 1, tq^-1 ] ]);;
tw := ListWithIdenticalEntries(4, 0 * tq);;
for tt in [1..Length(tv[1])] do
    tw[tv[1][tt]] := tv[2][tt];
od;

# --- [cell 50, code] ---
Verify("sparse matrix applied to a sparse vector = dense product", IsZero(tw - tD1 * [ 1, 0, tq^-1, 0 ]));
Verify("entries that cancel are not stored (a - a has no entries)", SQG_SpNnz(SQG_SpAdd(tS1, tS1, -1)) = 0);

#############################################################################
##  [cell 51, markdown]
##
## **Linear algebra over $F$.** In the GAP version that produced the stored outputs (4.12.1) `RankMat`, `NullspaceMat` and `BaseMat` have no method for matrices whose entries are rational functions ("no method found").
## The three functions below do Gaussian elimination with only `+`, `*`, `/` and `IsZero`, hence over any field, and the rest of the notebook uses them in place of the library functions:
## `SQG_RankMat(M)` is the rank, `SQG_BaseMat(M)` a basis (in echelon form) of the row space, and `SQG_NullspaceMat(M)` a basis of the **left** kernel $\{v:\ vM=0\}$ (as `NullspaceMat` does).
##
## `Same(a, b)` tests $a=b$ as `IsZero(a - b)`: in GAP a constant that results from rational-function arithmetic (for example $q_{12}\cdot\zeta^{11}q_{12}^{-1}$) is still a *rational function*, and `=` does not identify it with the number $\zeta^{11}$.
## `SQG_SpecializeEntry` / `SQG_SpSpecialize` substitute a value for the indeterminate in a rational function / a sparse matrix (an error if the value is a pole).
#############################################################################

# --- [cell 52, code] ---
# Substitute values for indeterminates in a rational function (an error if the value is a pole).
SQG_SpecializeEntry := function(x, indets, vals)
    local num, den, g;
    if not IsRationalFunction(x) then
        return x;
    fi;
    num := NumeratorOfRationalFunction(x);
    den := DenominatorOfRationalFunction(x);
    if IsZero(num) then
        return 0;
    fi;
    if IsZero(Value(den, indets, vals)) then
        # GAP does not always cancel multivariate fractions: the common factor is removed first.
        g   := Gcd(num, den);
        num := NumeratorOfRationalFunction(num / g);
        den := NumeratorOfRationalFunction(den / g);
        if IsZero(Value(den, indets, vals)) then
            Error("a pole at the values ", vals);
        fi;
    fi;
    return Value(num, indets, vals) / Value(den, indets, vals);
end;;

# --- [cell 53, code] ---
SQG_SpSpecialize := function(M, indets, vals)
    return SQG_SpMap(M, x -> SQG_SpecializeEntry(x, indets, vals));
end;;

# --- [cell 54, code] ---
# Rank, basis of the row space and left kernel by Gaussian elimination (any field: only +, *, / and IsZero are used).
SQG_RankMat := function(M)
    local A, r, c, i, p, k, f;
    if Length(M) = 0 or Length(M[1]) = 0 then
        return 0;
    fi;
    A := List(M, ShallowCopy);
    r := 0;
    for c in [1..Length(A[1])] do
        p := PositionProperty([r+1..Length(A)], i -> not IsZero(A[i][c]));
        if p = fail then
            continue;
        fi;
        p := r + p;
        r := r + 1;
        k := A[p];  A[p] := A[r];  A[r] := k;
        for i in [r+1..Length(A)] do
            if not IsZero(A[i][c]) then
                f := A[i][c] / A[r][c];
                A[i] := A[i] - f * A[r];
            fi;
        od;
    od;
    return r;
end;;

# --- [cell 55, code] ---
SQG_BaseMat := function(M)
    local A, r, c, i, p, k, f;
    if Length(M) = 0 or Length(M[1]) = 0 then
        return [];
    fi;
    A := List(M, ShallowCopy);
    r := 0;
    for c in [1..Length(A[1])] do
        p := PositionProperty([r+1..Length(A)], i -> not IsZero(A[i][c]));
        if p = fail then
            continue;
        fi;
        p := r + p;
        r := r + 1;
        k := A[p];  A[p] := A[r];  A[r] := k;
        for i in [r+1..Length(A)] do
            if not IsZero(A[i][c]) then
                f := A[i][c] / A[r][c];
                A[i] := A[i] - f * A[r];
            fi;
        od;
    od;
    return A{[1..r]};
end;;

# --- [cell 56, code] ---
# The left kernel: eliminate on the augmented matrix [ M | identity ]; the rows whose M-part vanishes give the kernel vectors.
SQG_NullspaceMat := function(M)
    local m, ncols, one, A, r, c, i, p, k, f;
    m := Length(M);
    if m = 0 then
        return [];
    fi;
    ncols := Length(M[1]);
    one   := One(M[1][1]);
    A := List([1..m], i -> Concatenation(M[i], List([1..m], j -> function() if i = j then return one; fi; return 0 * one; end())));
    r := 0;
    for c in [1..ncols] do
        p := PositionProperty([r+1..m], i -> not IsZero(A[i][c]));
        if p = fail then
            continue;
        fi;
        p := r + p;
        r := r + 1;
        k := A[p];  A[p] := A[r];  A[r] := k;
        for i in [r+1..m] do
            if not IsZero(A[i][c]) then
                f := A[i][c] / A[r][c];
                A[i] := A[i] - f * A[r];
            fi;
        od;
    od;
    return List([r+1..m], i -> A[i]{[ncols+1..ncols+m]});
end;;

# --- [cell 57, code] ---
Same := function(a, b)
    return IsZero(a - b);
end;;

# --- [cell 58, code] ---
# Tests, with a matrix whose entries are rational functions of an indeterminate sq (a different one from q12, below).
sq := Indeterminate(CF(12), "sq");;
Mt := [ [ sq, 1, 0 * sq ], [ 2 * sq, 2, 0 * sq ], [ 1 + sq, E(12), 1 / sq ] ];;
Verify("SQG_RankMat: the first two rows of a matrix with symbolic entries are proportional, the rank is 2", SQG_RankMat(Mt) = 2);
Verify("SQG_BaseMat: a basis of the row space has 2 elements and the same rank", Length(SQG_BaseMat(Mt)) = 2 and SQG_RankMat(SQG_BaseMat(Mt)) = 2);
Verify("SQG_NullspaceMat: one vector v with v M = 0", Length(SQG_NullspaceMat(Mt)) = 1 and ForAll(SQG_NullspaceMat(Mt), v -> ForAll(v * Mt, IsZero)));
Verify("the rank over F is the generic rank: [[sq,1],[1,sq]] has rank 2 over F, whereas its value at sq = 1, [[1,1],[1,1]], has rank 1",
       SQG_RankMat([ [ sq, 1 ], [ 1, sq ] ]) = 2 and SQG_RankMat([ [ 1, 1 ], [ 1, 1 ] ]) = 1);

#############################################################################
##  [cell 59, markdown]
##
## ## 7. The field, the parameter and the braiding
##
## * The coefficient field is $F=\mathbb Q(\zeta_{12})(q_{12})$: rational functions in the indeterminate $q_{12}$ over the cyclotomic field $\mathbb Q(\zeta_{12})=$ `CF(12)`, with `zeta := E(12)`.
## * The free parameter $q_{12}$ is an **indeterminate** (`Indeterminate(CF(12), "q12")`); nothing is assumed about it except that it is nonzero and transcendental over $\mathbb Q(\zeta_{12})$.
##   §14 compares with numerical values, including $q_{12}=1$ and $q_{12}$ a root of unity.
## * `SQG_BraidingFromDiagram(d, edge, upper)` builds the matrix $(q_{ij})$ from the vertex labels `d`, the edge labels `edge[i][j]` $=q_{ij}q_{ji}$ and the chosen entries `upper[i][j]` $=q_{ij}$.
## * `ConstantValue(x)` turns a constant rational function into the number (an error if `x` is not constant): the weights of [AAMR] are numbers, and the products $q_{ij}q_{ji}$ that enter their formulas are constants.
#############################################################################

# --- [cell 60, code] ---
# zeta = a primitive 12th root of unity; the two generators.
zeta := E(12);;
n    := 2;;

# --- [cell 61, code] ---
# The free parameter: an indeterminate over Q(zeta_12).
q12  := Indeterminate(CF(12), "q12");;

# --- [cell 62, code] ---
# The diagram of section 1:  vertex labels q_ii, the edge label q_12 q_21, and the chosen entry q_12 (the indeterminate).
vertexLabels := [ zeta^4, -1 ];;
edgeLabels   := [ [ 0, zeta^11 ], [ 0, 0 ] ];;
qm := SQG_BraidingFromDiagram(vertexLabels, edgeLabels, [ [ 0, q12 ], [ 0, 0 ] ]);;
Display(qm);

# --- [cell 63, code] ---
# A constant rational function as a number.
ConstantValue := function(x)
    if not IsRationalFunction(x) then
        return x;
    fi;
    if not IsConstantRationalFunction(x) then
        Error("ConstantValue: the rational function is not constant");
    fi;
    return Value(x, [ q12 ], [ 1 ]);
end;;

# --- [cell 64, code] ---
Verify("zeta has order 12 in the multiplicative group", Order(zeta) = 12);
Verify("q11 = zeta^4 has order 3 and q22 = -1 has order 2", Order(qm[1][1]) = 3 and Order(qm[2][2]) = 2);
Verify("q12 q21 = zeta^11 (the edge label of the diagram)", Same(qm[1][2] * qm[2][1], zeta^11));
Verify("q12 is not a number: the braiding depends on the indeterminate", not IsCyclotomic(qm[1][2]) and not IsConstantRationalFunction(qm[1][2]));
Verify("the products q_ij q_ji are constants: ConstantValue gives the matrix [[zeta^4, zeta^11], [zeta^11, 1]] of numbers",
       List([1..n], i -> List([1..n], j -> ConstantValue(qm[i][j] * qm[j][i]))) = [ [ zeta^8, zeta^11 ], [ zeta^11, 1 ] ]);

#############################################################################
##  [cell 65, markdown]
##
## ## 8. Root vectors and defining relations
##
## The root vectors are the braided commutators of §3: $x_{12}=\mathrm{ad}_c(x_1)(x_2)$, $x_{112}=\mathrm{ad}_c(x_1)(x_{12})$, $x_{11212}=\mathrm{ad}_c(x_{112})(x_{12})$. In the code, with `g` the list of the generators (polynomials or matrices):
##
## * `SQG_RootVectorsBy(ops, qm, g)` returns the five root vectors in the convex order $[x_1,\ x_{112},\ x_{11212},\ x_{12},\ x_2]$;
## * `SQG_RelsBy(ops, qm, r)` returns the three defining relations, from the list `r` of root vectors: $x_1^3$, $x_2^2$ and $x_{11212}x_{12}-\zeta^{10}q_{12}\,x_{12}x_{11212}$, written as the braided commutator $\mathrm{ad}_c(x_{11212})(x_{12})$ (with $\chi\big((3,2),(1,1)\big)=\zeta^{10}q_{12}$, checked below).
##
## These two functions and the data `rdeg`, `heights` are **the only parts of the notebook that depend on the algebra**.
##
## **A misprint in [AAMR, (5)].** The relation is printed there as $E_1^2=0$. It cannot be: $\partial_1(x_1^2)=(1+q_{11})\,x_1\neq0$ (the skew derivation of §6) because $q_{11}=\zeta^4\neq-1$, so $x_1^2\notin\mathcal J$ and $E_1^2\neq0$ in $\mathcal B(V)$;
## the PBW basis (13) of the same paper has $a_1\in\{0,1,2\}$, and their Remark 2.5 uses $F_1^3=0$. The exponent is the order $3$ of $q_{11}$. The cell below verifies the first claim, and §9 finds the relation in multidegree $(3,0)$ (and none in $(2,0)$).
#############################################################################

# --- [cell 66, code] ---
# Multidegrees of the positive roots (convex order) and the heights of the root vectors (x_beta^h = 0).
rdeg    := [ [1,0], [2,1], [3,2], [1,1], [0,1] ];;
heights := [ 3, 3, 2, 4, 2 ];;
rootNames := [ "x1", "x112", "x11212", "x12", "x2" ];;

# --- [cell 67, code] ---
# The root vectors x1, x112, x11212, x12, x2 (convex order) from the generators g = [g1, g2].
SQG_RootVectorsBy := function(ops, qm, g)
    local g12, g112, g11212;
    g12    := SQG_AdCBy(ops, qm, g[1],  [1,0], g[2],  [0,1]);       # ad_c(x1)(x2)
    g112   := SQG_AdCBy(ops, qm, g[1],  [1,0], g12,   [1,1]);       # ad_c(x1)(x12)
    g11212 := SQG_AdCBy(ops, qm, g112,  [2,1], g12,   [1,1]);       # ad_c(x112)(x12)
    return [ g[1], g112, g11212, g12, g[2] ];
end;;

# --- [cell 68, code] ---
# The three defining relations (listed by increasing total degree) from the list r = [ x1, x112, x11212, x12, x2 ].
SQG_RelsBy := function(ops, qm, r)
    return [ ops.mul(r[1], ops.mul(r[1], r[1])),                     # x1^3
             ops.mul(r[5], r[5]),                                    # x2^2
             SQG_AdCBy(ops, qm, r[3], [3,2], r[4], [1,1]) ];         # x11212 x12 - zeta^10 q12 x12 x11212
end;;

# --- [cell 69, code] ---
# The versions for polynomials of the free algebra.
SQG_RootVectors := qm -> SQG_RootVectorsBy(SQG_PolyOps, qm, List([1..2], SQG_Gen));;
SQG_RelsOf      := qm -> SQG_RelsBy(SQG_PolyOps, qm, SQG_RootVectors(qm));;

# --- [cell 70, code] ---
roots := SQG_RootVectors(qm);;
rels  := SQG_RelsOf(qm);;

# --- [cell 71, code] ---
Verify("the heights are the orders of q_beta,beta = chi(beta,beta): 3, 3, 2, 4, 2",
       List(rdeg, b -> Order(SQG_Chi(qm, b, b))) = heights);
Verify("chi((3,2),(1,1)) = zeta^10 q12 (the scalar in the third relation, [AAMR, (5)])",
       Same(SQG_Chi(qm, [3,2], [1,1]), zeta^10 * q12));
Verify("the three relations are homogeneous, of multidegrees (3,0), (0,2), (4,3)",
       List(rels, r -> SQG_RelationDegree(r, n)) = [ [3,0], [0,2], [4,3] ]);
dx1sq := SQG_SkewDer(1, [ [ [1,1] ], [ 1 ] ], qm);;
Verify("the relation printed as E1^2 = 0 in [AAMR, (5)] is not a relation of B(V): d_1(x1^2) = (1 + q11) x1 <> 0",
       Set(dx1sq[1]) = [ [1] ] and Sum(dx1sq[2]) = 1 + qm[1][1] and 1 + qm[1][1] <> 0);

#############################################################################
##  [cell 72, markdown]
##
## ## 9. Gröbner basis, dimension, Hilbert series and normal monomials
##
## GBNP computes a (reduced) Gröbner basis of the ideal generated by the three relations in the free algebra on two generators (`SGrobner`).
## The normal monomials (those without a leading monomial as a subword) are a basis of the quotient $Q=T(V)/I$, and `DimQA` is its dimension (it has to be finite).
## Whether $Q$ **is** $\mathcal B(V)$ is a separate question, settled in §11.
#############################################################################

# --- [cell 73, code] ---
Length(rels);

# --- [cell 74, code] ---
PrintNPList(rels);

# --- [cell 75, code] ---
# Build the quotient data inline.
#   GB  : reduced Groebner basis of the relations.
#   B   : normal monomials (BaseQA with degree bound 0 means "all normal monomials"; the quotient must be finite-dimensional).
#   one : the "one" of the coefficient field (used to put every coordinate in that field).
GB := SGrobner(rels);;
B  := List(BaseQA(GB, n, 0), p -> p[1][1]);;
A  := rec( GB := GB, B := B, dim := DimQA(GB, n), one := One(q12) );;

# --- [cell 76, code] ---
Print("Groebner basis (", Length(A.GB), " elements):\n");
PrintNPList(A.GB);
Print("\nDimension of the quotient algebra = ", A.dim, "\n");

# Hilbert series: number of normal monomials of each degree.
hilb := List([0..Maximum(List(A.B, Length))], d -> Number(A.B, m -> Length(m) = d));;
Print("Dimension by degree (0,1,2,...): ", hilb, "\n");

#############################################################################
##  [cell 77, markdown]
##
## The leading monomials of the Gröbner basis are
## $$x_2^2,\quad x_1^3,\quad x_2x_1x_2x_1x_2x_1^2,\quad x_2x_1x_2x_1^2x_2x_1^2,\quad (x_2x_1)^4,\quad x_2x_1^2x_2x_1^2x_2x_1^2,\quad x_2x_1x_2x_1^2x_2x_1x_2x_1^2$$
## (seven elements: the three relations are completed to a Gröbner basis by four more elements, which are consequences of them).
#############################################################################

# --- [cell 78, code] ---
# Hilbert series of a PBW basis: product over the roots of (1 + t^l + ... + t^((h-1) l)),  l = |beta|, h = height.
SQG_PBWHilbert := function(lengths, heights)
    local h, k, new, i, j;
    h := [ 1 ];
    for k in [1..Length(lengths)] do
        new := ListWithIdenticalEntries(Length(h) + (heights[k] - 1) * lengths[k], 0);
        for i in [1..Length(h)] do
            for j in [0..heights[k]-1] do
                new[i + j * lengths[k]] := new[i + j * lengths[k]] + h[i];
            od;
        od;
        h := new;
    od;
    return h;
end;;

# --- [cell 79, code] ---
Verify("dim = 144", A.dim = 144);
Verify("Groebner basis: 7 elements with the seven leading monomials listed above",
       Length(A.GB) = 7 and Set(List(A.GB, g -> g[1][1])) = Set([ [2,2], [1,1,1], [2,1,2,1,2,1,1], [2,1,2,1,1,2,1,1],
              [2,1,2,1,2,1,2,1], [2,1,1,2,1,1,2,1,1], [2,1,2,1,1,2,1,2,1,1] ]));
Verify("Hilbert series = prod (1 + t^|beta| + ... + t^((h-1)|beta|)) over the five positive roots",
       hilb = SQG_PBWHilbert(List(rdeg, Sum), heights));
Verify("Hilbert series = [1,2,3,4,5,7,9,11,12,12,12,12,12,11,9,7,5,4,3,2,1]",
       hilb = [1,2,3,4,5,7,9,11,12,12,12,12,12,11,9,7,5,4,3,2,1]);
Verify("dim = 3 * 3 * 2 * 4 * 2 = 144 (the product of the heights)", A.dim = Product(heights));

#############################################################################
##  [cell 80, markdown]
##
## The consequences listed in [AAMR, (15)] hold in the quotient: $x_{112}^3=x_{11212}^2=x_{12}^4=0$, and no lower power vanishes.
#############################################################################

# --- [cell 81, code] ---
# The reduction of a polynomial p modulo the Groebner basis; the result is zero iff p = 0 in the quotient.
IsZeroInQuotient := function(A, p)
    return Length(StrongNormalFormNP(p, A.GB)[1]) = 0;
end;;
SQG_PowerPoly := function(p, e)
    return SQG_Product(ListWithIdenticalEntries(e, p));
end;;
Verify("x_beta^h = 0 and x_beta^(h-1) <> 0 in the quotient, for the five root vectors",
       ForAll([1..5], k -> IsZeroInQuotient(A, SQG_PowerPoly(roots[k], heights[k]))
                           and not IsZeroInQuotient(A, SQG_PowerPoly(roots[k], heights[k] - 1))));

#############################################################################
##  [cell 82, markdown]
##
## ### Where do the three relations come from? A search by multidegree
##
## The three relations are not assumed to be minimal: for each multidegree $d$ (entries at most $12$, total degree at most $14$) `FindRelations` looks at the words of multidegree $d$ that are *normal* for the relations found so far
## and computes the kernel of the stacked skew derivations (a Nichols-ideal element of degree $d$ is one whose derivations all lie in the ideal); each kernel vector is a **new relation**. The search runs over $F$ ($q_{12}$ an indeterminate); the kernels are computed with `SQG_NullspaceMat`.
## It finds the relations in the multidegrees $(0,2)$, $(3,0)$ and $(4,3)$ and nowhere else in the range; in particular there is nothing in $(2,0)$, which confirms $E_1^3=0$ (§8).
#############################################################################

# --- [cell 83, code] ---
# The words of multidegree d that are normal for the leading monomials lms.
NormalWordsOfDegree := function(lms, d)
    local mset;
    mset := Concatenation(List([1..Length(d)], i -> ListWithIdenticalEntries(d[i], i)));
    return Filtered(PermutationsList(mset), w -> not ForAny(lms, mon ->
               ForAny([1..Length(w) - Length(mon) + 1], k -> w{[k..k + Length(mon) - 1]} = mon)));
end;;

# --- [cell 84, code] ---
# Minimal relations of the Nichols algebra of the braiding qm (a matrix over `field`), by multidegree in {0..bound}^n of total degree <= maxdeg.
FindRelations := function(qm, n, field, maxdeg, bound)
    local one, found, GB, lms, ds, d, W, M, k, e, Wk, pos, p, nf, v, c, kernel, vec;
    one := One(field);
    found := [];  GB := [];  lms := [];
    ds := Filtered(Tuples([0..bound], n), d -> Sum(d) >= 2 and Sum(d) <= maxdeg);
    SortBy(ds, d -> [ Sum(d), d ]);
    for d in ds do
        W := NormalWordsOfDegree(lms, d);
        if Length(W) = 0 then
            continue;
        fi;
        M := List(W, w -> []);                                  # row = the derivatives of a normal word
        for k in [1..n] do
            if d[k] = 0 then
                continue;
            fi;
            e  := ShallowCopy(d);  e[k] := e[k] - 1;
            Wk := NormalWordsOfDegree(lms, e);
            for pos in [1..Length(W)] do
                p  := SQG_SkewDer(k, [ [ W[pos] ], [ one ] ], qm);
                v  := ListWithIdenticalEntries(Length(Wk), 0 * one);
                if Length(p[1]) > 0 then
                    nf := StrongNormalFormNP(p, GB);
                    for c in [1..Length(nf[1])] do
                        v[Position(Wk, nf[1][c])] := nf[2][c];
                    od;
                fi;
                Append(M[pos], v);
            od;
        od;
        kernel := SQG_NullspaceMat(M);
        if Length(kernel) > 0 then
            for vec in kernel do
                Add(found, [ W{Filtered([1..Length(W)], i -> not IsZero(vec[i]))}, Filtered(vec, x -> not IsZero(x)) ]);
            od;
            Print("  multidegree ", d, ": ", Length(W), " normal words, ", Length(kernel), " new relation(s), dim B_d = ", Length(W) - Length(kernel), "\n");
            GB  := SGrobnerTrunc(found, maxdeg, ListWithIdenticalEntries(n, 1));
            lms := LMonsNP(GB);
        fi;
    od;
    return found;
end;;

# --- [cell 85, code] ---
# The search at the symbolic braiding qm: multidegrees with entries <= 12 and total degree <= 14.
foundRels := FindRelations(qm, n, CF(12), 14, 12);;

# --- [cell 86, code] ---
Print("  number of relations found: ", Length(foundRels), "\n");
GBfound := SGrobner(foundRels);;
GBrels  := SGrobner(rels);;
Verify("the search finds three relations, one in each multidegree (3,0), (0,2), (4,3)",
       Length(foundRels) = 3 and Set(List(foundRels, r -> SQG_RelationDegree(r, n))) = Set(List(rels, r -> SQG_RelationDegree(r, n))));
Verify("the relations of section 8 lie in the ideal generated by the relations found by the search",
       ForAll(rels, r -> StrongNormalFormNP(r, GBfound)[1] = []));
Verify("the relations found by the search lie in the ideal generated by the relations of section 8",
       ForAll(foundRels, r -> StrongNormalFormNP(r, GBrels)[1] = []));

#############################################################################
##  [cell 87, markdown]
##
## The search covers the multidegrees with entries at most $12$ and total degree at most $14$; it is evidence that the three relations are minimal, not a proof. The proof that they are **sufficient** is §11.
#############################################################################

#############################################################################
##  [cell 88, markdown]
##
## ## 10. The PBW basis, its normal forms and the change of coordinates
##
## For the exponent vectors $e=(e_1,\dots,e_5)$, $0\le e_k<h_k$ with $h=(3,3,2,4,2)$, the PBW element is $x_{\beta_5}^{e_5}\cdots x_{\beta_1}^{e_1}=x_2^{e_5}x_{12}^{e_4}x_{11212}^{e_3}x_{112}^{e_2}x_1^{e_1}$ (decreasing convex order, [AAMR, (13)]).
## `SQG_PBWExponents` lists the exponent vectors sorted as in §4, `SQG_PBWDegree` gives the multidegree $\sum_k e_k\beta_k$ and `SQG_PBWElement` builds the polynomial (the product of the root vectors, **before** applying any relation).
#############################################################################

# --- [cell 89, code] ---
# Multidegree  sum_k e_k * beta_k  of the PBW element with exponent vector e.
SQG_PBWDegree := function(e, rdeg)
    return Sum([1..Length(e)], k -> e[k] * rdeg[k]);
end;;

# All exponent vectors (0 <= e_k < heights[k]), sorted by total degree, then multidegree, then e itself.
SQG_PBWExponents := function(heights, rdeg)
    local exps;
    exps := Cartesian(List(heights, h -> [0..h-1]));
    SortBy(exps, e -> [ Sum(SQG_PBWDegree(e, rdeg)), SQG_PBWDegree(e, rdeg), e ]);
    return exps;
end;;

# The PBW element  roots[m]^e_m ... roots[2]^e_2 roots[1]^e_1  (decreasing order), as a polynomial.
SQG_PBWElement := function(e, roots)
    local factors, k, j;
    factors := [];
    for k in Reversed([1..Length(e)]) do
        for j in [1..e[k]] do
            Add(factors, roots[k]);
        od;
    od;
    return SQG_Product(factors);
end;;

# A readable name such as "x3x23x2x1" for the PBW element with exponent vector e.
SQG_PBWName := function(e, names)
    local s, k, j;
    s := "";
    for k in Reversed([1..Length(e)]) do
        for j in [1..e[k]] do
            Append(s, names[k]);
        od;
    od;
    if s = "" then
        return "1";
    fi;
    return s;
end;;

# --- [cell 90, code] ---
pbwExps  := SQG_PBWExponents(heights, rdeg);;
degs     := List(pbwExps, e -> SQG_PBWDegree(e, rdeg));;          # Z^2-degrees of the basis vectors
pbw      := List(pbwExps, e -> SQG_PBWElement(e, roots));;
pbwNames := List(pbwExps, e -> SQG_PBWName(e, rootNames));;

# --- [cell 91, code] ---
Print("  first 12 basis elements: ", pbwNames{[1..12]}, "\n");
Print("  last 3 basis elements:   ", pbwNames{[142..144]}, "\n");
Print("  words of the PBW polynomials: ", Sum(pbw, p -> Length(p[1])), " in total, at most ", Maximum(List(pbw, p -> Length(p[1]))), " in one element\n");

# --- [cell 92, code] ---
Verify("144 PBW elements; the first is 1 and the last is x2 x12^3 x11212 x112^2 x1^2",
       Length(pbw) = 144 and pbwExps[1] = [0,0,0,0,0] and pbwExps[144] = [2,2,1,3,1]);
Verify("each PBW element is homogeneous of the multidegree sum e_k beta_k",
       ForAll([1..144], i -> SQG_RelationDegree(pbw[i], n) = degs[i]));
Verify("the top element has multidegree (12,8) and total degree 20", degs[144] = [12,8] and Sum(degs[144]) = 20);

#############################################################################
##  [cell 93, markdown]
##
## ### Normal forms and blocks
##
## Reducing each of the $144$ PBW polynomials modulo the Gröbner basis directly is possible here but is avoided in the general code with the observation that
## $$x_{\beta_k}\cdot(\text{PBW element with the factor }x_{\beta_k}\text{ removed})$$
## is the PBW element, so its normal form is the normal form of $x_{\beta_k}$ times the **already reduced** previous element, where $\beta_k$ is the root of largest index in the element.
## `PBWNormalForms(A, roots, exps)` does this, going through the list in order (the removed element always comes earlier in the list because it has smaller total degree). It uses GBNP (`StrongNormalFormNP`), hence no prefix.
## The result is *the same class modulo the ideal*; the cell below compares it with the direct reduction of the PBW polynomial, for all $144$ elements.
##
## Next, the **change-of-basis matrix** $P$ (row $i$ = coordinates of the $i$-th PBW element in the normal monomials) is homogeneous: it is the direct sum of the blocks $P_d$, one per multidegree $d$, which are square
## because the PBW elements and the normal monomials have the same Hilbert series by multidegree (checked). `SQG_BlockBasis(A, nfs, degs)` builds the blocks, and `SQG_BlockInverses(PB)` their inverses, also stored as sparse rows.
## Then $P^{-1}=\bigoplus_d P_d^{-1}$. The record `PB` carries everything the matrix functions need.
#############################################################################

# --- [cell 94, code] ---
# Coordinates of a polynomial p (mod the ideal) in the basis A.B of normal monomials (GBNP: StrongNormalFormNP).
NormalCoords := function(A, p)
    local nf, v, i;
    nf := StrongNormalFormNP(p, A.GB);
    v  := ListWithIdenticalEntries(Length(A.B), 0 * A.one);     # zero vector in the coefficient field
    for i in [1..Length(nf[1])] do
        v[Position(A.B, nf[1][i])] := nf[2][i] * A.one;
    od;
    return v;
end;;

# --- [cell 95, code] ---
# Normal forms of all the PBW elements, each from the previous one (the element without its root of largest index).
PBWNormalForms := function(A, roots, exps)
    local dict, nfs, pos, e, hi, e2, prev, nf;
    dict := NewDictionary(exps[1], true);
    nfs  := [];
    for pos in [1..Length(exps)] do
        e := exps[pos];
        if Sum(e) = 0 then
            nf := [ [ [] ], [ A.one ] ];                                      # the identity
        else
            hi := Maximum(Filtered([1..Length(e)], k -> e[k] > 0));           # the first factor (largest index)
            e2 := ShallowCopy(e);  e2[hi] := e2[hi] - 1;
            prev := LookupDictionary(dict, e2);
            nf := StrongNormalFormNP(SQG_MulPoly(roots[hi], prev), A.GB);
        fi;
        AddDictionary(dict, e, nf);
        Add(nfs, nf);
    od;
    return nfs;
end;;

# --- [cell 96, code] ---
# The blocks of the change of basis: PB.ds = the distinct multidegrees, PB.J[b] / PB.W[b] = positions of the PBW elements / of the normal monomials
# of the multidegree PB.ds[b], PB.P[b] = the block P_d (row a = coordinates of the PBW element J[b][a] in the normal monomials W[b]).
SQG_BlockBasis := function(A, nfs, degs)
    local n, wdeg, ds, J, W, P, dict, blockOf, localOf, b, d, t, a, M, widx;
    n    := Length(degs[1]);
    wdeg := List(A.B, w -> SQG_MultiDegree(w, n));
    ds   := Set(degs);
    dict := NewDictionary(A.B[1], true);                         # normal monomial -> position in A.B
    for t in [1..Length(A.B)] do
        AddDictionary(dict, A.B[t], t);
    od;
    J := [];  W := [];  P := [];  blockOf := [];  localOf := [];
    for b in [1..Length(ds)] do
        d := ds[b];
        Add(J, Filtered([1..Length(degs)], j -> degs[j] = d));
        Add(W, Filtered([1..Length(wdeg)], j -> wdeg[j] = d));
        if Length(J[b]) <> Length(W[b]) then
            Error("the number of PBW elements and of normal monomials differ in the multidegree ", d);
        fi;
        for t in [1..Length(W[b])] do
            blockOf[W[b][t]] := b;
            localOf[W[b][t]] := t;
        od;
        M := List(J[b], j -> ListWithIdenticalEntries(Length(W[b]), 0 * A.one));
        for a in [1..Length(J[b])] do
            for t in [1..Length(nfs[J[b][a]][1])] do
                widx := LookupDictionary(dict, nfs[J[b][a]][1][t]);
                M[a][localOf[widx]] := nfs[J[b][a]][2][t];
            od;
        od;
        Add(P, M);
    od;
    return rec( nfs := nfs, degs := degs, ds := ds, J := J, W := W, P := P, wdict := dict, blockOf := blockOf, localOf := localOf );
end;;

# --- [cell 97, code] ---
# The inverse blocks (entries in lowest terms), also as sparse rows [columns, values]; they are added to the record.
SQG_BlockInverses := function(PB)
    PB.Pinv   := List(PB.P, M -> List(M^-1, row -> List(row, SQG_Cancel)));
    PB.PinvSp := List(PB.Pinv, M -> List(M, function(row)
                     local cs;
                     cs := Filtered([1..Length(row)], c -> not IsZero(row[c]));
                     return [ cs, row{cs} ];
                 end));
    return PB;
end;;

# --- [cell 98, code] ---
nfs := PBWNormalForms(A, roots, pbwExps);;
PB  := SQG_BlockBasis(A, nfs, degs);;
Print("  multidegrees: ", Length(PB.ds), "; sizes of the blocks (size, how many): ", Collected(List(PB.J, Length)), "\n");
Print("  largest blocks: multidegrees ", Filtered(PB.ds, d -> Length(PB.J[Position(PB.ds, d)]) = 8), ", 8 elements each\n");

# --- [cell 99, code] ---
Verify("PBW elements and normal monomials have the same number of elements in each of the 47 multidegrees",
       Length(PB.ds) = 47 and ForAll([1..Length(PB.ds)], b -> Length(PB.J[b]) = Length(PB.W[b])));
Verify("the incremental normal forms agree with the direct reduction of the PBW polynomials (all 144 elements)",
       ForAll([1..144], j -> IsZero(NormalCoords(A, pbw[j]) - NormalCoords(A, nfs[j]))));

#############################################################################
##  [cell 100, markdown]
##
## **The PBW elements are a basis (over $F$: for generic $q_{12}$).** They are a basis of the quotient iff every block $P_d$ is invertible, and that is checked directly (rank of each block). §14 repeats it at numerical values of $q_{12}$.
#############################################################################

# --- [cell 101, code] ---
Verify("every block P_d of the change of basis is invertible: the 144 PBW elements are a basis of the quotient",
       ForAll(PB.P, M -> SQG_RankMat(M) = Length(M)));
PB := SQG_BlockInverses(PB);;

#############################################################################
##  [cell 102, markdown]
##
## ## 11. The algebra defined by the relations *is* $\mathcal B(V)$ (check with skew derivations)
##
## Let $I$ be the ideal generated by the three relations, $Q=T(V)/I$ (the algebra of dimension 144 computed above) and $\mathcal J$ the Nichols ideal, so $\mathcal B(V)=T(V)/\mathcal J$.
## Two facts prove $I=\mathcal J$ (the notebook computes both):
##
## * **(a) $I\subseteq\mathcal J$.** $\mathcal J$ is characterized by: $x\in\mathcal J^m$ ($m\ge2$) iff $\partial_i(x)\in\mathcal J^{m-1}$ for every $i$. The relations are homogeneous
##   and $\partial_i(axb)=a\,\partial_i(x\,\cdot)+\partial_i(a)\,(g_i\cdot xb)$, so $\partial_i(I)\subseteq I$ as soon as $\partial_i(r)\in I$ for each *generator* $r$ of $I$; then induction on the degree gives $I\subseteq\mathcal J$.
##   In the computation: the normal form of $\partial_i(r)$ is $0$ for the three relations and the two derivations.
## * **(b) $\mathcal J\subseteq I$.** The derivations descend to $Q$ by (a). In $Q$ the image $\mathcal J/I$ is a graded ideal stable under all $\partial_i$; if it were nonzero, an element $x\neq0$ of minimal positive degree in it would satisfy
##   $\partial_i(x)\in(\mathcal J/I)^{m-1}=0$ for all $i$. But the joint kernel of $\partial_1,\partial_2$ on $Q$ is $\Bbbk\cdot1$ (degree 0): in **every** multidegree $d\neq0$ the stacked matrix of the two derivations
##   (a map from the $\dim Q_d$-dimensional space $Q_d$ to $\bigoplus_i Q_{d-\varepsilon_i}$) is injective, so the sum of the ranks over the 46 multidegrees $d\neq0$ is $\dim Q-1=143$.
##
## The matrices are computed by one general function: `ActionMat(A, PB, act)` is the sparse matrix, in the PBW basis, of the linear map that sends a polynomial `p` to `act(p)` and is homogeneous of some degree.
## Column $j$ is obtained by applying `act` to the reduced PBW polynomial $j$, reducing modulo the Gröbner basis, and multiplying by the inverse block $P_d^{-1}$ (column convention of §4).
## `DerMat(A, PB, i, qm)` is the matrix of $\partial_i$; `LeftMat` (§12) and `YMat` (§13) are the same function with another `act`. They use GBNP (`StrongNormalFormNP`), hence no prefix.
#############################################################################

# --- [cell 103, code] ---
# Sparse matrix, in the PBW basis, of a homogeneous linear map act on the quotient algebra (column j = coordinates of act(basis[j])).
ActionMat := function(A, PB, act)
    local cols, j, nf, b, t, coords, row, c, rows, vals;
    cols := [];
    for j in [1..Length(PB.nfs)] do
        nf := StrongNormalFormNP(act(PB.nfs[j]), A.GB);
        if Length(nf[1]) = 0 then
            Add(cols, [ [], [] ]);
            continue;
        fi;
        b := PB.blockOf[LookupDictionary(PB.wdict, nf[1][1])];             # the multidegree block of the result
        coords := ListWithIdenticalEntries(Length(PB.W[b]), 0 * A.one);
        for t in [1..Length(nf[1])] do
            if PB.blockOf[LookupDictionary(PB.wdict, nf[1][t])] <> b then
                Error("the map is not homogeneous");
            fi;
            row := PB.PinvSp[b][PB.localOf[LookupDictionary(PB.wdict, nf[1][t])]];       # (normal monomial) * P^-1
            for c in [1..Length(row[1])] do
                coords[row[1][c]] := coords[row[1][c]] + nf[2][t] * row[2][c];
            od;
        od;
        rows := [];  vals := [];
        for t in [1..Length(coords)] do
            if not IsZero(coords[t]) then
                Add(rows, PB.J[b][t]);                                       # increasing, since PB.J[b] is
                Add(vals, SQG_Cancel(coords[t]));
            fi;
        od;
        Add(cols, [ rows, vals ]);
    od;
    return rec( n := Length(PB.nfs), cols := cols );
end;;

# Matrix of the skew derivation d_i on the quotient algebra.
DerMat := function(A, PB, i, qm)
    return ActionMat(A, PB, p -> SQG_SkewDer(i, p, qm));
end;;

# --- [cell 104, code] ---
# (a)  d_i(r) = 0 in the quotient, for every relation r and every i.
for k in [1..Length(rels)] do
    Verify(Concatenation("relation ", String(k), ", multidegree ", String(SQG_RelationDegree(rels[k], n)),
                         ": d_1(r), d_2(r) vanish in the quotient"),
           ForAll([1..n], i -> IsZero(NormalCoords(A, SQG_SkewDer(i, rels[k], qm)))));
od;

#############################################################################
##  [cell 105, markdown]
##
## For (b) the stacked matrix of the derivations is never formed as a whole: `SQG_StackedRanks(D, PB, zero)` returns, for each multidegree $d$, the rank of the dense block obtained by stacking the blocks of $\partial_1,\partial_2$ on the vectors of degree $d$.
## The blocks are small ($\le 8$ columns).
#############################################################################

# --- [cell 106, code] ---
# Rank, for each multidegree block b, of the stacked blocks of the matrices D[1], ..., D[n] (zero = the zero of the coefficient field).
SQG_StackedRanks := function(D, PB, zero)
    local ranks, b, d, S, i, e, b2;
    ranks := [];
    for b in [1..Length(PB.ds)] do
        d := PB.ds[b];
        S := [];
        for i in [1..Length(D)] do
            e := ShallowCopy(d);  e[i] := e[i] - 1;
            b2 := Position(PB.ds, e);
            if b2 <> fail then
                Append(S, SQG_SpBlock(D[i], PB.J[b2], PB.J[b], zero));
            fi;
        od;
        if Length(S) = 0 then
            Add(ranks, 0);
        else
            Add(ranks, SQG_RankMat(S));
        fi;
    od;
    return ranks;
end;;

# --- [cell 107, code] ---
# (b)  the stacked derivations are injective in every multidegree d <> 0.
D := List([1..n], i -> DerMat(A, PB, i, qm));;
Print("  nonzero entries of d_1, d_2 (each matrix is 144 x 144): ", List(D, SQG_SpNnz), "\n");
Verify("d_i lowers the Z^2-degree by e_i (i = 1,2)",
       ForAll([1..n], i -> SQG_SpGradedOK(D[i], -IdentityMat(n)[i], degs)));
ranksD := SQG_StackedRanks(D, PB, 0 * A.one);;
Print("  sum of the ranks over the multidegrees = ", Sum(ranksD), "\n");
Verify("in every multidegree d <> 0 the stacked derivations are injective (rank = number of basis vectors of degree d)",
       ForAll([1..Length(PB.ds)], b -> Sum(PB.ds[b]) = 0 or ranksD[b] = Length(PB.J[b])));
Verify("rank = dim - 1 = 143: the common kernel of the derivations is the constants", Sum(ranksD) = A.dim - 1);
Print("  => the Nichols ideal is generated by the three relations: B(V) = T(V)/I has dimension 144.\n");

#############################################################################
##  [cell 108, markdown]
##
## ## 12. Matrices of left multiplication by $x_1,x_2$ in the PBW basis
##
## `LeftMat(A, PB, x)` returns the sparse matrix of $y\mapsto x\,y$ in the PBW basis, with the column convention of §4: it is `ActionMat` with the map $p\mapsto x\,p$ (the product of polynomials followed by the reduction modulo the Gröbner basis).
#############################################################################

# --- [cell 109, code] ---
# Sparse matrix of  y -> x*y  in the PBW basis (column j = coordinates of x * basis[j]).
LeftMat := function(A, PB, x)
    return ActionMat(A, PB, p -> SQG_MulPoly(x, p));
end;;

# --- [cell 110, code] ---
L := List([1..n], i -> LeftMat(A, PB, SQG_Gen(i)));;

Print("  nonzero entries of L_x1, L_x2 (each matrix is 144 x 144): ", List(L, SQG_SpNnz), "\n");
for i in [1..n] do
    Print("  number of distinct nonzero entries of L_x", i, ": ", Length(Collected(Concatenation(List(L[i].cols, col -> col[2])))), "\n");
od;

#############################################################################
##  [cell 111, markdown]
##
## ### Checks
##
## * the operators of the root vectors are the braided commutators of the $L_{x_i}$ (computed with `SQG_RootVectorsBy` and `SQG_SpOps`) and agree with `LeftMat` of the root-vector polynomials (checked for $x_{12}$, $x_{112}$ and $x_{11212}$);
## * the **three defining relations hold for the matrices** (`SQG_RelsBy` with `SQG_SpOps`);
## * the matrices respect the $\mathbb Z^2$-grading: $L_{x_\beta}$ raises the degree by $\beta$;
## * the top element $x_2\,x_{12}^3\,x_{11212}\,x_{112}^2\,x_1^2$ acts as the matrix unit $E_{144,1}$ (`SQG_PowerProduct(ops, r, e)` is the product $r_m^{e_m}\cdots r_1^{e_1}$ in decreasing order);
## * **regular representation**: applying the root matrices to $e_1=1$ in the order of the PBW product gives back every basis vector $e_i$. Hence $x\mapsto L_x$ is faithful.
##   It is an algebra homomorphism because the multiplication is associative.
#############################################################################

# --- [cell 112, code] ---
# Matrices of the five root vectors (convex order), from the two generators.
Lroot := SQG_RootVectorsBy(SQG_SpOps, qm, L);;
Print("  nonzero entries of the five root matrices: ", List(Lroot, SQG_SpNnz), "\n");
Verify("L_{x12}, L_{x112} and L_{x11212} (braided commutators of the L_i) = LeftMat of the root-vector polynomials",
       ForAll([2, 3, 4], k -> SQG_SpIsZero(SQG_SpAdd(Lroot[k], LeftMat(A, PB, roots[k]), -1))));

# --- [cell 113, code] ---
# The three defining relations, evaluated on the matrices.
relMats := SQG_RelsBy(SQG_SpOps, qm, Lroot);;
for k in [1..Length(relMats)] do
    Verify(Concatenation("relation ", String(k), " (multidegree ", String(SQG_RelationDegree(rels[k], n)), ") holds for the matrices"),
           SQG_SpIsZero(relMats[k]));
od;

# --- [cell 114, code] ---
# Grading.
for k in [1..5] do
    Verify(Concatenation("L_", rootNames[k], " has degree ", String(rdeg[k])), SQG_SpGradedOK(Lroot[k], rdeg[k], degs));
od;

# --- [cell 115, code] ---
# The product r_m^e_m ... r_1^e_1 (decreasing order) of the list r of root matrices or polynomials; e = the exponent vector.
SQG_PowerProduct := function(ops, r, e)
    local result, k, j;
    result := fail;
    for k in Reversed([1..Length(r)]) do
        for j in [1..e[k]] do
            if result = fail then
                result := r[k];
            else
                result := ops.mul(result, r[k]);
            fi;
        od;
    od;
    return result;
end;;

# --- [cell 116, code] ---
# The top element: every root vector to the power (height - 1).
topExp := heights - 1;;
Ltop   := SQG_PowerProduct(SQG_SpOps, Lroot, topExp);;
Verify("L_{x2 x12^3 x11212 x112^2 x1^2} = E_{144,1}",
       SQG_SpNnz(Ltop) = 1 and Ltop.cols[1][1] = [ 144 ] and IsOne(Ltop.cols[1][2][1]));

# --- [cell 117, code] ---
# Regular representation: the PBW element with exponents e is obtained from e_1 = 1 by applying the root matrices,
# the rightmost factor (x1) first.
SQG_SpApplyPBW := function(e, Lroot, one)
    local v, k, j;
    v := [ [ 1 ], [ one ] ];
    for k in [1..Length(e)] do
        for j in [1..e[k]] do
            v := SQG_SpApply(Lroot[k], v);
        od;
    od;
    return v;
end;;

# --- [cell 118, code] ---
Verify("L_{e_i} e_1 = e_i for the 144 PBW elements (the regular representation is faithful)",
       ForAll([1..144], function(i)
           local v;
           v := SQG_SpApplyPBW(pbwExps[i], Lroot, A.one);
           return v[1] = [ i ] and IsOne(v[2][1]);
       end));

#############################################################################
##  [cell 119, markdown]
##
## ## 13. The Verma module and the dictionary with [AAMR]
##
## **The module.** The Verma module of weight $\beta$ is $\mathsf V(\beta)=\mathcal B(V)\otimes\Bbbk_\beta$, with basis $e_j\otimes v$ ($e_j$ the PBW basis, $v=1\otimes1$ the top vector).
##
## * $x_i$ acts by left multiplication: the matrices $L_{x_i}$ of §12 (they do not depend on $\beta$).
## * $K_i$ acts on $e\otimes v$ of $\mathbb Z^2$-degree $d$ by the scalar $\kappa_i\prod_j(q_{ij}q_{ji})^{d_j}$, where $\kappa_i$ is the scalar by which $K_i$ acts on $v$. Here $q_{11}^2=\zeta^8$ and $q_{12}q_{21}=\zeta^{11}$, $q_{22}^2=1$, so
##   $K_1=\kappa_1\,\mathrm{diag}\big(\zeta^{8d_1+11d_2}\big)$ and $K_2=\kappa_2\,\mathrm{diag}\big(\zeta^{11d_1}\big)$.
## * $y_i$ is determined by $y_iv=0$ and the cross relations $\;y_ix_j=q_{ji}\,x_jy_i+\delta_{i,j}(1-K_i)\;$, $\;K_ix_j=q_{ij}q_{ji}\,x_jK_i$. Unwinding them on a word $a_1\cdots a_m$:
## $$y_i(a_1\cdots a_m\,v)=\sum_{k:\ a_k=i}\Big(\prod_{l<k}q_{a_l,i}\Big)\Big(1-\kappa_i\prod_{l>k}q_{i,a_l}q_{a_l,i}\Big)\;a_1\cdots\widehat{a_k}\cdots a_m\,v .$$
##
## `SQG_YAction(i, p, qm, kappa)` applies the formula to a polynomial, and `YMat(A, PB, i, qm, kappa)` gives the sparse matrix of $y_i$ in the PBW basis (it is `ActionMat` with that map; it is well defined on the quotient, which is checked below).
## The formula is **affine in $\kappa_i$ and does not involve $\kappa_j$, $j\ne i$**, so $Y_i=Y_i^{(0)}+\kappa_i\,Y_i^{(1)}$ with two constant sparse matrices (the specializations $\kappa_i=0$ and $\kappa_i=1$); the matrices at any weight are then a cheap sparse combination.
##
## **The dictionary with [AAMR].** In $\mathcal U$ the relations are $g\,E_j=\sigma_j(g)E_jg$, $\sigma E_j=\sigma(g_j)E_j\sigma$ and $E_kF_i-F_iE_k=\delta_{k,i}(g_i-\sigma_i^{-1})$ [AAMR, (7)], and $M(\lambda)=\mathcal U/\big(\mathcal UF_1+\mathcal UF_2+\sum_{g\in\Gamma}\mathcal U(g-\lambda(g))\big)\simeq\mathcal B(V)$ with $E_i=x_i$ acting by left multiplication [AAMR, (8)].
## Put $K_i:=g_i\sigma_i\in\Gamma$ and $\lambda_i:=\lambda(g_i\sigma_i)$. Since $q_{ij}=\sigma_j(g_i)$, $K_i$ acts on a vector $w\in M(\lambda)$ of degree $d$ by $\lambda_i\prod_j(q_{ij}q_{ji})^{d_j}$: **so $\kappa_i=\lambda_i$.** For the lowering operators, $g_i\,w=\lambda(g_i)\prod_jq_{ij}^{d_j}\,w$ and $\sigma_i^{-1}w=\lambda(\sigma_i)^{-1}\prod_jq_{ji}^{-d_j}\,w$, hence
## $$\lambda(\sigma_i)F_iE_kw=E_k\,\lambda(\sigma_i)F_iw-\delta_{k,i}\Big(\lambda_i\prod_jq_{ij}^{d_j}-\prod_jq_{ji}^{-d_j}\Big)w .$$
## Define $Y_i:=\lambda(\sigma_i)\,q_{ii}^{-1}\prod_jq_{ji}^{d_j}\;F_i$ on the vectors of degree $d$ (a nonzero scalar depending only on the degree). Then $Y_iE_kw=q_{ki}E_kY_iw+\delta_{k,i}\,(1-K_i)w$ and $Y_iv=0$, the relations above:
## $M(\lambda)$ **is** $\mathsf V(\beta)$ with $\kappa_i=\lambda_i$. Rescaling by nonzero scalars that depend only on the degree does not change the graded submodules, so $N(\lambda)$ and $\mathsf L(\lambda)=M(\lambda)/N(\lambda)$ of [AAMR, §0.3] are the maximal graded submodule and the simple quotient of $\mathsf V(\beta)$, with the same dimensions in every degree.
## This is how the weights of [AAMR] ($\lambda_1,\lambda_2$) are fed to the code below. It is a hand computation, not a theorem of this notebook; §15–§17 test it (a wrong dictionary would not reproduce Ш and Table 1).
#############################################################################

# --- [cell 120, code] ---
# Action of y_i on a polynomial p (applied to the top vector v): formula in the text above.
SQG_YAction := function(i, p, qm, kappa)
    local mons, cfs, m, w, k, pre, suf;
    mons := [];  cfs := [];
    for m in [1..Length(p[1])] do
        w := p[1][m];
        for k in [1..Length(w)] do
            if w[k] = i then
                pre := Product(w{[1..k-1]},         j -> qm[j][i]);                  # y_i passes x_j: factor q_{j,i}
                suf := Product(w{[k+1..Length(w)]}, j -> qm[i][j] * qm[j][i]);       # K_i passes x_j: factor q_ij q_ji
                Add(mons, Concatenation(w{[1..k-1]}, w{[k+1..Length(w)]}));          # the letter a_k is deleted
                Add(cfs,  p[2][m] * pre * (1 - kappa[i] * suf));
            fi;
        od;
    od;
    if mons = [] then
        return [ [], [] ];
    fi;
    return [ mons, cfs ];
end;;

# --- [cell 121, code] ---
# Sparse matrix of y_i on V(beta) in the PBW basis of B(V).
YMat := function(A, PB, i, qm, kappa)
    return ActionMat(A, PB, p -> SQG_YAction(i, p, qm, kappa));
end;;

# --- [cell 122, code] ---
# K_i: diagonal matrices, kappa_i * prod_j (q_ij q_ji)^(d_j) on the basis vector of degree d.
SQG_KMatrices := function(qm, kappa, degs)
    return List([1..Length(qm)], i -> SQG_SpDiagonal(List(degs, d ->
               kappa[i] * Product([1..Length(qm)], j -> (qm[i][j] * qm[j][i])^d[j]))));
end;;

# --- [cell 124, code] ---
# Y_i = Y_i^(0) + kappa_i Y_i^(1): the specializations kappa_i = 0 and kappa_i = 1 (the other entry of the weight is not used by Y_i).
Y0  := List([1..n], i -> YMat(A, PB, i, qm, [ 0, 0 ]));;
Y1  := List([1..n], i -> SQG_SpAdd(YMat(A, PB, i, qm, [ 1, 1 ]), Y0[i], -1));;
Ysp := kv -> List([1..n], i -> SQG_SpAdd(Y0[i], Y1[i], kv[i]));;

Print("  nonzero entries of Y_1^(0), Y_2^(0), Y_1^(1), Y_2^(1): ", List(Y0, SQG_SpNnz), " ", List(Y1, SQG_SpNnz), "\n");

#############################################################################
##  [cell 125, markdown]
##
## ### Checks: the module structure
##
## At several weights $\kappa$ (including weights where the Verma module is not simple, and a non-rational one):
##
## * $y_iv=0$: the first column of each $Y_i$ is zero;
## * $y_i$ is **well defined** on $\mathcal B(V)$: it sends every element of the Gröbner basis (the relations) to $0$ modulo the ideal;
## * the cross relations hold **as matrices**: $Y_iL_{x_j}-q_{ji}L_{x_j}Y_i=\delta_{i,j}(1-K_i)$ and $K_iL_{x_j}=q_{ij}q_{ji}L_{x_j}K_i$. (Together with $y_iv=0$ they determine the action on all of $\mathsf V(\beta)$.)
## * $K_1=\kappa_1\mathrm{diag}(\zeta^{8d_1+11d_2})$, $K_2=\kappa_2\mathrm{diag}(\zeta^{11d_1})$;
## * $Y_i$ lowers the $\mathbb Z^2$-degree by $\varepsilon_i$, and $Y_1^3=Y_2^2=0$ (as $F_1^3=F_2^2=0$ in $\mathcal U$).
#############################################################################

# --- [cell 126, code] ---
# Kronecker delta, and the identity matrix (with the coefficients in $F$).
Kd  := function(i, j)
           if i = j then
               return 1;
           fi;
           return 0;
       end;;

# --- [cell 127, code] ---
IdN := SQG_SpIdentity(144, One(q12));;

# --- [cell 128, code] ---
# All the module checks at the weight kv.
CheckModule := function(kv)
    local Yk, Km, i, j, ok;
    Yk := Ysp(kv);
    Km := SQG_KMatrices(qm, kv, degs);
    ok := ForAll(Yk, M -> Length(M.cols[1][1]) = 0);
    ok := ok and ForAll(A.GB, g -> ForAll([1..n], i -> IsZero(NormalCoords(A, SQG_YAction(i, g, qm, kv)))));
    for i in [1..n] do
        for j in [1..n] do
            ok := ok and SQG_SpIsZero(SQG_SpAdd(SQG_SpAdd(SQG_SpMul(Yk[i], L[j]), SQG_SpMul(L[j], Yk[i]), -qm[j][i]),
                                                SQG_SpAdd(IdN, Km[i], -1), -Kd(i, j)));
            ok := ok and SQG_SpIsZero(SQG_SpAdd(SQG_SpMul(Km[i], L[j]), SQG_SpMul(L[j], Km[i]), -qm[i][j] * qm[j][i]));
        od;
        ok := ok and SQG_SpGradedOK(Yk[i], -IdentityMat(n)[i], degs);
    od;
    ok := ok and SQG_SpIsZero(SQG_SpMul(Yk[1], SQG_SpMul(Yk[1], Yk[1]))) and SQG_SpIsZero(SQG_SpMul(Yk[2], Yk[2]));
    ok := ok and SQG_SpIsZero(SQG_SpAdd(Km[1], SQG_SpDiagonal(List(degs, d -> kv[1] * zeta^(8 * d[1] + 11 * d[2]))), -1));
    ok := ok and SQG_SpIsZero(SQG_SpAdd(Km[2], SQG_SpDiagonal(List(degs, d -> kv[2] * zeta^(11 * d[1]))), -1));
    return ok;
end;;

# --- [cell 129, code] ---
testWeights := [ [ 2, 3 ], [ -1/3, zeta^5 ], [ 1, 1 ], [ zeta^8, -1 ], [ zeta^4, zeta^3 ] ];;
for kv in testWeights do
    Verify(Concatenation("module checks at the weight kappa = ", String(kv)), CheckModule(kv));
od;

#############################################################################
##  [cell 130, markdown]
##
## ## 14. Specializing $q_{12}$: a numerical computation, independent of the symbolic one
##
## The symbolic computation proves identities in $F$. Two questions remain.
##
## 1. *Do the symbolic matrices specialize to what a numerical computation gives?* `UfoRun(v)` repeats, **from scratch and with numbers only**, the chain of sections 8–13 at $q_{12}=v$ (relations, Gröbner basis, PBW normal forms, blocks, the derivation check of §11, the matrices $L_{x_i}$, $Y_i^{(0)}$, $Y_i^{(1)}$).
##    The symbolic matrices of §12–13, with $q_{12}$ replaced by $v$, must be the numerical ones. This also tests the rational-function arithmetic of GAP. The values are $q_{12}=1$, $2$, a negative integer, rationals, and roots of unity of orders $12,3,4$.
## 2. *At which values of $q_{12}$ could the symbolic results fail to specialize?* The only way is a pole. The cell after the runs checks that every denominator that occurs in the matrices $L_{x_i}$, $Y_i^{(0)}$, $Y_i^{(1)}$, in the blocks $P_d$ of the PBW change of basis and in their inverses is a power of $q_{12}$:
##    these objects are therefore defined for **every nonzero** $q_{12}$. (A rank that is generic over $F$ can still drop at special values; that is what the numerical runs probe.)
#############################################################################

# --- [cell 131, code] ---
# The chain of sections 8-13 with numbers only, for the value q12v of the free parameter.
UfoRun := function(q12v)
    local qq, rl, G, Aq, rt, nfq, PBq, inv, Dq, Lq, Lrq, Y0q, Y1q;
    qq  := SQG_BraidingFromDiagram(vertexLabels, edgeLabels, [ [ 0, q12v ], [ 0, 0 ] ]);
    rl  := SQG_RelsOf(qq);
    G   := SGrobner(rl);
    Aq  := rec( GB := G, B := List(BaseQA(G, n, 0), p -> p[1][1]), dim := DimQA(G, n), one := One(zeta) );
    rt  := SQG_RootVectors(qq);
    nfq := PBWNormalForms(Aq, rt, pbwExps);
    PBq := SQG_BlockBasis(Aq, nfq, degs);
    inv := ForAll(PBq.P, M -> SQG_RankMat(M) = Length(M));
    PBq := SQG_BlockInverses(PBq);
    Dq  := List([1..n], i -> DerMat(Aq, PBq, i, qq));
    Lq  := List([1..n], i -> LeftMat(Aq, PBq, SQG_Gen(i)));
    Lrq := SQG_RootVectorsBy(SQG_SpOps, qq, Lq);
    Y0q := List([1..n], i -> YMat(Aq, PBq, i, qq, [ 0, 0 ]));
    Y1q := List([1..n], i -> SQG_SpAdd(YMat(Aq, PBq, i, qq, [ 1, 1 ]), Y0q[i], -1));
    return rec( q12 := q12v, qm := qq, A := Aq, PB := PBq, invertible := inv, L := Lq,
                hilbert := List([0..Maximum(List(Aq.B, Length))], d -> Number(Aq.B, m -> Length(m) = d)),
                killed := ForAll(rl, r -> ForAll([1..n], i -> IsZero(NormalCoords(Aq, SQG_SkewDer(i, r, qq))))),
                rankD := Sum(SQG_StackedRanks(Dq, PBq, 0 * Aq.one)),
                relationsHold := ForAll(SQG_RelsBy(SQG_SpOps, qq, Lrq), SQG_SpIsZero),
                Y0 := Y0q, Y1 := Y1q );
end;;

q12values := [ 1, 2, -1, -3/5, 7/2, zeta^5, zeta^4, zeta^3 ];;
runs      := List(q12values, UfoRun);;

# --- [cell 132, code] ---
for r in runs do
    Verify(Concatenation("q12 = ", String(r.q12), ": dim 144, the Hilbert series of section 9, the PBW blocks are invertible"),
           r.A.dim = 144 and r.hilbert = hilb and r.invertible);
    Verify(Concatenation("q12 = ", String(r.q12), ": the relations are killed by the derivations and the stacked ranks add up to 143"),
           r.killed and r.rankD = 143);
    Verify(Concatenation("q12 = ", String(r.q12), ": the three relations hold for the matrices of left multiplication"), r.relationsHold);
od;

# --- [cell 133, code] ---
# The symbolic matrices of sections 12-13, with q12 replaced by the value v, against the numerical ones.
SpecSame := function(Ssym, Snum, v)
    return SQG_SpIsZero(SQG_SpAdd(SQG_SpSpecialize(Ssym, [ q12 ], [ v ]), Snum, -1));
end;;

# --- [cell 134, code] ---
for r in runs do
    Verify(Concatenation("q12 = ", String(r.q12), ": the symbolic L_x1, L_x2, Y_i^(0), Y_i^(1) specialized at q12 are the numerical matrices"),
           ForAll([1..n], i -> SpecSame(L[i], r.L[i], r.q12) and SpecSame(Y0[i], r.Y0[i], r.q12) and SpecSame(Y1[i], r.Y1[i], r.q12)));
od;

# --- [cell 135, code] ---
# Denominators: a rational function whose denominator is a single term c * q12^k (a Laurent polynomial in q12).
HasMonomialDenominator := function(x)
    if not IsRationalFunction(x) then
        return true;
    fi;
    return Length(ExtRepPolynomialRatFun(DenominatorOfRationalFunction(x))) = 2;
end;;

# --- [cell 136, code] ---
SpEntries := M -> Concatenation(List(M.cols, c -> c[2]));;

# --- [cell 137, code] ---
Verify("every entry of L_x1, L_x2, Y_i^(0), Y_i^(1) has a denominator that is a power of q12 (up to a constant)",
       ForAll(Concatenation(L, Y0, Y1), M -> ForAll(SpEntries(M), HasMonomialDenominator)));
Verify("every entry of the blocks P_d of the PBW change of basis, and of their inverses, has a denominator that is a power of q12",
       ForAll(Concatenation(PB.P, PB.Pinv), M -> ForAll(Concatenation(M), HasMonomialDenominator)));

#############################################################################
##  [cell 138, markdown]
##
## ## 15. The top vector: $y_{\mathrm{top}}x_{\mathrm{top}}$, the scalar $c(\beta)$ and the Shapovalov determinant of [AAMR]
##
## With $x_{\mathrm{top}}=x_2\,x_{12}^3\,x_{11212}\,x_{112}^2\,x_1^2$ (the element of degree $20$, §12) and $y_{\mathrm{top}}$ the same product of the root vectors $y_\beta$ built from $y_1,y_2$ with the **same** braided commutators,
## $$y_{\mathrm{top}}\,x_{\mathrm{top}}\,v=c(\beta)\,v,\qquad c(\beta)=c(\kappa_1,\kappa_2).$$
## In matrix terms $Y_{\mathrm{top}}X_{\mathrm{top}}=c\,E_{1,1}$, because $X_{\mathrm{top}}=E_{144,1}$ and, by the grading, $Y_{\mathrm{top}}$ has a single possible nonzero entry, $(1,144)$, namely $c$.
## `TopScalar(qq, Yn)` computes it from the matrices $Y_i$ at a weight.
##
## **The target.** [AAMR, (10)] give the Shapovalov determinant (Heckenberger–Yamane) as a product of nine factors,
## $$\text{Ш}=(\zeta^4\lambda_1^{-1}-\zeta^4)(\zeta^4\lambda_1^{-1}-\zeta^8)(\zeta^2\lambda_1^{-2}\lambda_2^{-1}-\zeta^8)(\zeta^2\lambda_1^{-2}\lambda_2^{-1}-\zeta^4)(\lambda_1^{-3}\lambda_2^{-2}+1)\,
## (\zeta^{10}\lambda_1^{-1}\lambda_2^{-1}-\zeta^9)(\zeta^{10}\lambda_1^{-1}\lambda_2^{-1}+1)(\zeta^{10}\lambda_1^{-1}\lambda_2^{-1}-\zeta^3)(\lambda_2^{-1}-1),$$
## with $\lambda_i=\kappa_i$ (§13). If the dictionary of §13 is right and $c(\beta)$ carries the same information, then $c$ must be, up to a constant, this product. Multiplying each factor by the monomial that clears its denominator
## gives a **polynomial** $P(\kappa)=\kappa_1^{12}\kappa_2^{8}\,$Ш$(\kappa)$ of bidegree $(12,8)$ (`UfoPoly`; `UfoShapovalov` is the product exactly as printed).
## Both sides are polynomials of bidegree at most $(12,8)$: $c$ because $Y_{\mathrm{top}}$ is a product of $12$ factors $Y_1=Y_1^{(0)}+\kappa_1Y_1^{(1)}$ and $8$ factors $Y_2=Y_2^{(0)}+\kappa_2Y_2^{(1)}$ (every root vector is a polynomial in $y_1,y_2$ of the multidegree of the root).
## Two polynomials of bidegree at most $(12,8)$ that agree on a $13\times9$ grid of points are equal, so the identity $c=C\cdot P$ is **proved** by the exact computation on such a grid. Here the coefficients of the polynomials in $\kappa$ are elements of the field $F$, and the argument works over any field: $C\in F$ is a function of $q_{12}$ only.
#############################################################################

# --- [cell 139, code] ---
# The scalar c: Y_top = product of the y-root vectors, each to the power (height - 1); only the entry (1,144) can be nonzero.
TopScalar := function(qq, Yn)
    local Yr, Yt;
    Yr := SQG_RootVectorsBy(SQG_SpOps, qq, Yn);
    Yt := SQG_PowerProduct(SQG_SpOps, Yr, topExp);
    if SQG_SpNnz(Yt) = 0 then
        return 0 * zeta;
    fi;
    if SQG_SpNnz(Yt) <> 1 or Yt.cols[144][1] <> [ 1 ] then
        Error("Y_top has a nonzero entry outside (1,144)");
    fi;
    return Yt.cols[144][2][1];
end;;

# --- [cell 140, code] ---
# The Shapovalov determinant of [AAMR, (10)], factor by factor as printed, and the polynomial P = kappa1^12 kappa2^8 * Sh.
UfoShapovalov := function(l)
    local l1, l2;
    l1 := l[1];  l2 := l[2];
    return (zeta^4 / l1 - zeta^4) * (zeta^4 / l1 - zeta^8) * (zeta^2 / (l1^2 * l2) - zeta^8) * (zeta^2 / (l1^2 * l2) - zeta^4)
           * (1 / (l1^3 * l2^2) + 1)
           * (zeta^10 / (l1 * l2) - zeta^9) * (zeta^10 / (l1 * l2) + 1) * (zeta^10 / (l1 * l2) - zeta^3) * (1 / l2 - 1);
end;;

# --- [cell 141, code] ---
UfoPoly := function(k)
    local k1, k2;
    k1 := k[1];  k2 := k[2];
    return (zeta^4 - zeta^4 * k1) * (zeta^4 - zeta^8 * k1) * (zeta^2 - zeta^8 * k1^2 * k2) * (zeta^2 - zeta^4 * k1^2 * k2)
           * (1 + k1^3 * k2^2)
           * (zeta^10 - zeta^9 * k1 * k2) * (zeta^10 + k1 * k2) * (zeta^10 - zeta^3 * k1 * k2) * (1 - k2);
end;;

# --- [cell 142, code] ---
Verify("P = kappa1^12 kappa2^8 * Sh at six weights (the polynomial is the printed product with the denominators cleared)",
       ForAll([ [2,3], [5,-1/7], [3,3], [zeta,zeta^2+1], [-2,1/3], [7,11] ], k -> UfoPoly(k) = k[1]^12 * k[2]^8 * UfoShapovalov(k)));

# --- [cell 143, code] ---
# A first look at the weight (2,3): Y_top X_top = c E_{1,1}.
Ytop := SQG_PowerProduct(SQG_SpOps, SQG_RootVectorsBy(SQG_SpOps, qm, Ysp([2,3])), topExp);;
Verify("the only nonzero entry of Y_top is (1,144)", SQG_SpNnz(Ytop) = 1 and Ytop.cols[144][1] = [ 1 ]);
cc := Ytop.cols[144][2][1];;
YX := SQG_SpMul(Ytop, Ltop);;
Verify("Y_top X_top = c * E_{1,1}", SQG_SpNnz(YX) = 1 and YX.cols[1][1] = [ 1 ] and IsZero(YX.cols[1][2][1] - cc));
Print("  c(2,3) = ", cc, "\n  P(2,3) = ", UfoPoly([2,3]), "\n  c(2,3) / P(2,3) = ", cc / UfoPoly([2,3]), "\n");

# --- [cell 144, code] ---
# The identity c = C * P on a 13 x 9 grid of weights; returns C (an element of F, or a number) or fail if the identity does not hold on the grid.
TopScalarGrid := function(qq, Y0q, Y1q)
    local Cq, kv, ok, k1, k2, Yk;
    Yk := kv -> List([1..n], i -> SQG_SpAdd(Y0q[i], Y1q[i], kv[i]));
    Cq := TopScalar(qq, Yk([2,3])) / UfoPoly([2,3]);
    ok := true;
    for k1 in [2..14] do
        for k2 in [2..10] do
            if not IsZero(TopScalar(qq, Yk([k1, k2])) - Cq * UfoPoly([k1, k2])) then
                ok := false;
            fi;
        od;
    od;
    if ok then
        return Cq;
    fi;
    return fail;
end;;

# --- [cell 145, code] ---
Cmain := TopScalarGrid(qm, Y0, Y1);;
Verify("c(kappa) = C * P(kappa) at all 13 x 9 = 117 grid points kappa in {2..14} x {2..10}: an identity of polynomials of bidegree (12,8)", Cmain <> fail);
Verify("the constant C is nonzero", Cmain <> fail and not IsZero(Cmain));
Print("  C = ", Cmain, "\n");

#############################################################################
##  [cell 146, markdown]
##
## **Conclusion of this section.** Over $F$ (with $q_{12}$ an indeterminate), as polynomials in $\kappa_1,\kappa_2$,
## $$c(\beta)=C_0\,q_{12}^{-26}\,\kappa_1^{12}\kappa_2^{8}\;\text{Ш}(\kappa),$$
## with Ш the product of the nine factors **as printed in [AAMR, (10)]** and $C_0\in\mathbb Q(\zeta_{12})$ a number that the next cell finds exactly. Each of the nine factors occurs exactly once; $\kappa_1^{12}\kappa_2^8$ only cancels the denominators of Ш.
## So the zeros of $c$ in the torus $\kappa_1\kappa_2\neq0$ are the zeros of Ш, and this was **not assumed**: the closed form of the rank-3 and rank-4 notebooks was an observation, this one is proved by the grid argument.
## The dependence on $q_{12}$ is the **monomial** $q_{12}^{-26}$: it is exact here, whereas the companion notebook can only observe it at eight values.
#############################################################################

# --- [cell 147, code] ---
Verify("C is a monomial in q12: C * q12^26 is a constant", IsConstantRationalFunction(Cmain * q12^26));
C0 := ConstantValue(Cmain * q12^26);;
Print("  C0 = ", C0, "     C = C0 * q12^-26\n");
Verify("C0 = -120 zeta^4 - 60 zeta^8 - 104 zeta^11, the value C(1) found by the numerical notebook", C0 = -120 * zeta^4 - 60 * zeta^8 - 104 * zeta^11);
Verify("C0 is nonzero", not IsZero(C0));

# --- [cell 148, code] ---
Cvalues := List(runs, r -> TopScalarGrid(r.qm, r.Y0, r.Y1));;
Verify("the numerical computations of section 14 satisfy c = C * P on the grid, at each of the eight values of q12", ForAll(Cvalues, c -> c <> fail));
Verify("their constants are the symbolic C specialized: C(v) = C0 * v^-26 for the eight values v of q12",
       ForAll([1..Length(runs)], i -> Cvalues[i] = C0 * runs[i].q12^-26));

#############################################################################
##  [cell 149, markdown]
##
## ## 16. The simple quotient $\mathsf L(\lambda)$ and Table 1 of [AAMR]
##
## When $c(\beta)=0$ the Verma module is not simple. The simple quotient $\mathsf L(\beta)$ is computed multidegree by multidegree from the matrices $Y_i$ at a numerical weight $\kappa$ (their entries are rational functions of $q_{12}$, and the ranks below are ranks over $F$: the dimensions for generic $q_{12}$):
## let $T_0=(1)$ and, for the multidegree $d$, let $T_d$ be a basis of the row space of the stacked matrices $T_{d-\varepsilon_i}\cdot Y_i[\text{degree }d-\varepsilon_i,\ \text{degree }d]$.
## Then $\dim\mathsf L(\beta)_d=\mathrm{rank}\,T_d$ (these rows are the functionals $w\mapsto(Y_{u_1}\cdots Y_{u_k}w)_{\text{component on }v}$, i.e. the Shapovalov form in degree $d$).
## The blocks $Y_i[\cdot,\cdot]$ are small (at most $8\times8$).
## `SQG_SimpleQuotient(Yn, PB)` returns the multidegrees (sorted by total degree), the dimensions of $\mathsf L(\beta)_d$ and of $\mathsf V(\beta)_d$ (the same function as in the rank-4 notebook).
## The correctness argument for this recursion (that it computes the quotient by the maximal graded submodule) is the one of the rank-one case; its written proof is pending in the report of the project.
#############################################################################

# --- [cell 150, code] ---
# Dimensions of the simple quotient by multidegree: Yn = sparse matrices Y_i at a numerical weight, PB = the block record of section 10.
SQG_SimpleQuotient := function(Yn, PB)
    local nn, ds, J, T, dimL, dimV, k, d, R, i, e, pe, Rb;
    nn := Length(Yn);
    ds := ShallowCopy(PB.ds);
    SortBy(ds, d -> [ Sum(d), d ]);
    T := [];  dimL := [];  dimV := [];
    for k in [1..Length(ds)] do
        d := ds[k];
        J := PB.J[Position(PB.ds, d)];
        if Sum(d) = 0 then
            Rb := [ [ 1 ] ];
        else
            R := [];
            for i in [1..nn] do
                e := ShallowCopy(d);  e[i] := e[i] - 1;
                pe := Position(ds, e);
                if pe <> fail and Length(T[pe]) > 0 then
                    Append(R, T[pe] * SQG_SpBlock(Yn[i], PB.J[Position(PB.ds, e)], J, 0));
                fi;
            od;
            if Length(R) > 0 and not IsZero(R) then
                Rb := SQG_BaseMat(R);
            else
                Rb := [];
            fi;
        fi;
        Add(T, Rb);
        Add(dimL, Length(Rb));
        Add(dimV, Length(J));
    od;
    return rec( degrees := ds, dims := dimL, vdims := dimV );
end;;

# --- [cell 151, code] ---
# Hilbert series of the simple quotient, by total degree.
SQG_HilbertByHeight := function(S)
    local h, k;
    h := ListWithIdenticalEntries(Maximum(List(S.degrees, Sum)) + 1, 0);
    for k in [1..Length(S.degrees)] do
        h[Sum(S.degrees[k]) + 1] := h[Sum(S.degrees[k]) + 1] + S.dims[k];
    od;
    return h;
end;;

# --- [cell 152, code] ---
# The first multidegree (in the order of S.degrees) where L(beta) is smaller than the Verma module (fail if none).
SQG_FirstDrop := function(S)
    local k;
    k := First([1..Length(S.degrees)], t -> S.dims[t] < S.vdims[t]);
    if k = fail then
        return fail;
    fi;
    return S.degrees[k];
end;;

#############################################################################
##  [cell 153, markdown]
##
## ### The 47 families
##
## [AAMR] pack the weights in the five conditions
## $$\lambda_1\in S_1=\{1,\zeta^8\},\qquad \lambda_1^2\lambda_2\in S_2=\{-1,\zeta^{10}\},\qquad \lambda_1^3\lambda_2^2=-1,\qquad \lambda_1\lambda_2\in S_3=\{\zeta,\zeta^4,\zeta^7\},\qquad \lambda_2=1,$$
## which are the vanishing of the **nine factors** of Ш (two for $S_1$, two for $S_2$, one, three for $S_3$, one). `UfoConditions(l)` returns the nine truth values.
## The weights are organised in classes $\mathcal C_j$ by the number $j$ of conditions that hold: $\mathcal C_0=\{\mathfrak I_1\}$ (generic), $\mathcal C_1=\{\mathfrak I_2,\dots,\mathfrak I_{10}\}$ (one of the nine factors vanishes; $\mathfrak I_2,\mathfrak I_3$ for $S_1$, $\mathfrak I_4,\mathfrak I_5$ for $S_2$,
## $\mathfrak I_6$ for the cubic condition, $\mathfrak I_7,\mathfrak I_8,\mathfrak I_9$ for $S_3$, $\mathfrak I_{10}$ for $\lambda_2=1$) and the $37$ remaining families $\mathfrak I_{11},\dots,\mathfrak I_{47}$ are single points of $\mu_{12}^2$.
## `UfoFamily(l)` implements exactly this recipe (definition by the conditions (12), the first line of each family in [AAMR, §0.4]).
##
## The data of **Table 1** (dimension, maximal degree, and the family of $\mathsf L(\lambda)^\varphi$) are typed in from the paper (checked against the PDF); they are **not** used by the computation.
## For $\mathfrak I_1,\dots,\mathfrak I_{10}$ (infinite families) a representative is chosen that is not a root of unity when possible, and `UfoFamily` verifies that it satisfies exactly the intended conditions.
#############################################################################

# --- [cell 154, code] ---
# Table 1 of [AAMR]: dim L(lambda), maximal degree, family of L(lambda)^phi, for the families I1, ..., I47 (typed from the paper).
T1dim := [ 144,48,96,48,96,72,36,72,108,72,11,11,23,25,37,37,47,11,35,71,61,49,47,85,37,25,35,25,47,37,61,61,71,71,85,35,37,11,61,35,37,71,25,23,49,47,1 ];;
T1deg := [ [12,8],[10,8],[11,8],[8,6],[10,7],[9,6],[9,5],[10,6],[11,7],[12,7],[5,4],[5,4],[7,5],[7,5],[9,6],[8,6],[10,7],[5,3],[8,5],[11,7],
           [9,6],[9,6],[8,6],[10,7],[8,5],[8,5],[9,5],[7,5],[8,6],[8,6],[10,6],[9,6],[9,6],[9,6],[10,7],[9,5],[8,5],[5,3],[10,6],[8,5],
           [9,6],[11,7],[8,5],[7,5],[9,6],[10,7],[0,0] ];;
T1phi := [ 1,2,3,4,5,6,7,8,9,10,12,11,44,28,41,30,46,38,40,42,32,45,29,35,37,43,36,14,23,16,39,21,34,33,24,27,25,18,31,19,15,20,26,13,22,17,47 ];;

# The points of the families I11, ..., I47: lambda = (zeta^a, zeta^b) for the pairs [a, b] below.
T1pts := [ [0,1],[0,4],[0,7],[0,3],[0,9],[0,6],[0,10], [8,5],[8,8],[8,11],[8,3],[8,9],[8,2],[8,6], [11,8],[5,8],[4,9],[9,4],[6,6],[2,2],[6,10],
           [10,6],[2,6],[4,3],[3,4], [1,0],[2,0],[3,0],[4,0],[5,0],[6,0],[7,0],[8,0],[9,0],[10,0],[11,0], [0,0] ];;

# --- [cell 155, code] ---
# The nine conditions: lambda1 = 1, lambda1 = zeta^8, lambda1^2 lambda2 = -1, = zeta^10, lambda1^3 lambda2^2 = -1,
# lambda1 lambda2 = zeta, zeta^4, zeta^7, lambda2 = 1  (the zeros of the nine factors of Sh).
UfoConditions := function(l)
    local l1, l2;
    l1 := l[1];  
    l2 := l[2];
    return [ l1 = 1, l1 = zeta^8, l1^2 * l2 = -1, l1^2 * l2 = zeta^10, l1^3 * l2^2 = -1,
             l1 * l2 = zeta, l1 * l2 = zeta^4, l1 * l2 = zeta^7, l2 = 1 ];
end;;

# --- [cell 156, code] ---
# The family of lambda by the conditions (12): none -> I1, exactly one -> I2..I10 (in the order of the conditions), several -> I11..I47 (looked up).
UfoFamily := function(l)
    local b, k, pos;
    b := UfoConditions(l);
    k := Number(b, x -> x);
    if k = 0 then
        return 1;
    fi;
    if k = 1 then
        return Position(b, true) + 1;
    fi;
    pos := First([1..Length(T1pts)], t -> l = [ zeta^T1pts[t][1], zeta^T1pts[t][2] ]);
    if pos = fail then
        return fail;
    fi;
    return 10 + pos;
end;;

# --- [cell 157, code] ---
# Representatives: I1 .. I10 (not roots of unity when possible), then the 37 points.
reps := Concatenation( [ [2,3], [1,2], [zeta^8,2], [2,-1/4], [2,zeta^10/4], [-4,1/8], [2,zeta/2], [2,zeta^4/2], [2,zeta^7/2], [2,1] ],
                       List(T1pts, p -> [ zeta^p[1], zeta^p[2] ]) );;

# --- [cell 158, code] ---
Verify("each of the 47 representatives satisfies exactly the conditions of its family (UfoFamily(reps[i]) = i)",
       Length(reps) = 47 and ForAll([1..47], i -> UfoFamily(reps[i]) = i));
Verify("the representatives of I1..I10 satisfy 0, 1, ..., 1 conditions and those of I11..I47 at least two",
       List(reps, r -> Number(UfoConditions(r), x -> x)){[1..10]} = [ 0, 1, 1, 1, 1, 1, 1, 1, 1, 1 ]
       and ForAll(reps{[11..47]}, r -> Number(UfoConditions(r), x -> x) >= 2));

# A weight that satisfies at least two of the conditions is a pair of roots of unity of order dividing 12: checked on all of mu_72^2.
w72 := E(72);;
Verify("in mu_72^2 (5184 weights) the weights that satisfy at least two conditions are exactly the 37 points of I11..I47 (all in mu_12^2)",
       Set(Filtered(List(Cartesian([0..71], [0..71]), ab -> [ w72^ab[1], w72^ab[2] ]), l -> Number(UfoConditions(l), x -> x) >= 2))
       = Set(reps{[11..47]}));

# --- [cell 159, code] ---
# dim L, the maximal multidegrees of L (those d with L_d <> 0 such that no other d' >= d has L_d' <> 0) and the dimension at the maximal degree.
UfoSimple := function(Y0q, Y1q, PBq, l)
    local Yk, S, supp, mx, topdim;
    Yk   := List([1..n], i -> SQG_SpAdd(Y0q[i], Y1q[i], l[i]));
    S    := SQG_SimpleQuotient(Yk, PBq);
    supp := S.degrees{ Filtered([1..Length(S.degrees)], t -> S.dims[t] > 0) };
    mx   := Filtered(supp, d -> not ForAny(supp, e -> e <> d and e[1] >= d[1] and e[2] >= d[2]));
    topdim := List(mx, d -> S.dims[Position(S.degrees, d)]);
    return rec( dim := Sum(S.dims), max := mx, topdim := topdim, S := S );
end;;

# --- [cell 160, code] ---
# The numbers q_ij q_ji (they do not depend on q12).
qq := List([1..n], i -> List([1..n], j -> ConstantValue(qm[i][j] * qm[j][i])));;

# --- [cell 161, code] ---
# The weight of the vector of degree d in V(lambda): K_i acts by lambda_i prod_j (q_ij q_ji)^d_j.
UfoWeightAt := function(l, d)
    return List([1..n], k -> l[k] * Product([1..n], j -> qq[k][j]^d[j]));
end;;

# --- [cell 162, code] ---
# One row of the comparison with Table 1: dim, maximal degree, and the family of mu^-1 where mu is the weight of the top vector
# (by [AAMR, Lemma 1.3], L(lambda)^phi = L(mu^-1)).
UfoRow := function(l)
    local r, d, mu;
    r  := UfoSimple(Y0, Y1, PB, l);
    d  := r.max[1];
    mu := UfoWeightAt(l, d);
    return rec( 
             dim := r.dim, 
             max := r.max, 
             topdim := r.topdim, 
             phi := UfoFamily(List(mu, x -> x^-1)) );
end;;

# --- [cell 163, code] ---
rows := List(reps, UfoRow);;

# --- [cell 164, code] ---
for i in [1..47] do
    Print("  I", i, 
          ":  dim L = ", rows[i].dim, 
          "  max degree ", rows[i].max[1], 
          "  phi: I", rows[i].phi,
          "      Table 1: ", T1dim[i], 
          ", ", T1deg[i], 
          ", I", T1phi[i], 
          "\n");
od;

# --- [cell 165, code] ---
Verify("the maximal degree of L(lambda) is unique and L(lambda) is one-dimensional there ([AAMR, Lemma 1.3]), for the 47 families",
       ForAll(rows, r -> Length(r.max) = 1 and r.topdim = [ 1 ]));
Verify("dim L(lambda) = Table 1 for the 47 families", List(rows, r -> r.dim) = T1dim);
Verify("maximal degree of L(lambda) = Table 1 for the 47 families", List(rows, r -> r.max[1]) = T1deg);
Verify("the family of L(lambda)^phi (the weight of the top vector, inverted) = column phi of Table 1 for the 47 families",
       List(rows, r -> r.phi) = T1phi);

#############################################################################
##  [cell 166, markdown]
##
## ### A consistency check for the families of class $\mathcal C_1$
##
## For each family of $\mathcal C_1$, [AAMR, Cor. 2.2–2.24] identify the maximal submodule: $N(\lambda)\simeq\mathsf L(\chi_1^a\chi_2^b\lambda)$ for an explicit $(a,b)$ and a family $\mathfrak I_k$,
## where $\chi_i\in\widehat\Gamma$, $\chi_i(g,\sigma)=\sigma_i(g)\sigma(g_i)$, i.e. $(\chi_1^a\chi_2^b\lambda)_j=\lambda_j\,(q_{1j}q_{j1})^a(q_{2j}q_{j2})^b$. The computation can test the *numerical shadow* of that statement:
## the weight $\chi_1^a\chi_2^b\lambda$ lies in $\mathfrak I_k$ and $\dim N(\lambda)=144-\dim\mathsf L(\lambda)$ equals $\dim\mathsf L(\chi_1^a\chi_2^b\lambda)$ (not that the two modules are isomorphic).
#############################################################################

# --- [cell 167, code] ---
# [family, [a, b], target family] for the corollaries of section 2 of [AAMR]: N(lambda) = L(chi1^a chi2^b lambda), the new weight lies in I_target.
shifts := [ [2,[1,0],3], [3,[2,0],2], [4,[2,1],5], [5,[4,2],4], [6,[3,2],6], [7,[1,1],9], [8,[2,2],8], [9,[3,3],7], [10,[0,1],10] ];;
UfoShift := function(l, ab)
    return List([1..n], j -> l[j] * qq[1][j]^ab[1] * qq[2][j]^ab[2]);
end;;
Verify("C1: the shifted weight chi1^a chi2^b lambda lies in the family announced in [AAMR, Cor. 2.2-2.24]",
       ForAll(shifts, s -> UfoFamily(UfoShift(reps[s[1]], s[2])) = s[3]));
Verify("C1: dim N(lambda) = 144 - dim L(lambda) = dim L(chi1^a chi2^b lambda)",
       ForAll(shifts, s -> 144 - rows[s[1]].dim = UfoSimple(Y0, Y1, PB, UfoShift(reps[s[1]], s[2])).dim));

#############################################################################
##  [cell 168, markdown]
##
## ### The numerical runs
##
## The dimensions above are ranks over $F$ (generic $q_{12}$). The numerical matrices $Y_i^{(0)},Y_i^{(1)}$ of the eight runs of §14 allow the same test at the eight values of $q_{12}$.
#############################################################################

# --- [cell 169, code] ---
Verify("for each of the eight numerical values of q12 of section 14, dim L(lambda) at the 47 representatives is the dimension of Table 1",
       ForAll(runs, r -> List(reps, l -> UfoSimple(r.Y0, r.Y1, r.PB, l).dim) = T1dim));

#############################################################################
##  [cell 170, markdown]
##
## ## 17. All 144 weights of $\mu_{12}^2$ and Table 6 of [AAMR]
##
## [AAMR, Example 3.39] take $\Lambda=\mathbb Z_{12}=\langle g_2\rangle$, $g_1=g_2^8$, $\sigma_1(g_2)=\zeta^{11}$, $\sigma_2(g_2)=-1$ (so $q_{12}=1$) and count the simple modules of each dimension (their Table 6).
## Here $\Gamma=\Lambda\times\widehat\Lambda$ has $144$ elements and a character $\lambda$ of $\Gamma$ is a pair $(\sigma_0,g_0)$, $\lambda(g\sigma)=\sigma_0(g)\sigma(g_0)$. Writing $\sigma_0=\tau^s$, $g_0=g_2^t$ with $\tau(g_2)=\zeta$, one gets
## $$(\lambda_1,\lambda_2)=\big(\zeta^{8s+11t},\ \zeta^{s+6t}\big),\qquad \det\begin{pmatrix}8&11\\1&6\end{pmatrix}=37\equiv1\pmod{12},$$
## so $\lambda\mapsto(\lambda_1,\lambda_2)$ is a **bijection** from $\widehat\Gamma$ onto $\mu_{12}^2$, and Table 6 counts the points of $\mu_{12}^2$ by the dimension of $\mathsf L(\lambda)$.
## (Only the numbers $\lambda_1,\lambda_2$ enter. The computation below is over $F$, with $q_{12}$ an indeterminate; Table 1 of [AAMR] does not depend on $q_{12}$, and §16 tests the 47 representatives at the eight numerical values of §14.)
##
## The cell below computes, for each of the 144 weights, the family by the conditions (12), $\dim\mathsf L(\lambda)$ and $c(\lambda)$.
#############################################################################

# --- [cell 171, code] ---
# The 144 weights (zeta^a, zeta^b): family by the conditions, dim L, c(kappa) = top scalar, the nine conditions.
Ucheck := function(a, b)
    local l, r;
    l := [ zeta^a, zeta^b ];
    r := UfoSimple(Y0, Y1, PB, l);
    return rec( ab := [a, b], l := l, fam := UfoFamily(l), dim := r.dim,
                c := TopScalar(qm, List([1..n], i -> SQG_SpAdd(Y0[i], Y1[i], l[i]))), bits := UfoConditions(l) );
end;;
allRes := List(Cartesian([0..11], [0..11]), ab -> Ucheck(ab[1], ab[2]));;

# --- [cell 172, code] ---
Verify("every one of the 144 weights belongs to one of the 47 families", ForAll(allRes, r -> r.fam <> fail));
Verify("dim L(lambda) = the dimension of Table 1 for the family of lambda, at all 144 weights", ForAll(allRes, r -> r.dim = T1dim[r.fam]));
Verify("c(lambda) = 0  <=>  dim L(lambda) < 144  <=>  one of the nine conditions holds  <=>  lambda is not in I1, at all 144 weights",
       ForAll(allRes, r -> (IsZero(r.c) = (r.dim < 144)) and (r.dim < 144) = ForAny(r.bits, x -> x) and (r.fam <> 1) = (r.dim < 144)));
Verify("c(lambda) = C * P(lambda) at the 144 weights", ForAll(allRes, r -> Same(r.c, Cmain * UfoPoly(r.l))));
Print("  number of weights in each family (family, number): ", Collected(List(allRes, r -> r.fam)), "\n");
Verify("the families I6 and I10 contain no weight of mu_12^2 (as remarked in [AAMR, Example 3.39])",
       Number(allRes, r -> r.fam in [ 6, 10 ]) = 0);
Verify("each of the families I11, ..., I47 has exactly one weight", ForAll([11..47], k -> Number(allRes, r -> r.fam = k) = 1));

#############################################################################
##  [cell 173, markdown]
##
## ### The counts: Table 6 of [AAMR]
##
## The number of weights of each dimension is computed from the 144 values above and compared with Table 6 (pairs $[\text{number},\dim]$; the dimension-$1$ module is not in their table).
#############################################################################

# --- [cell 174, code] ---
# [number of weights, dimension] pairs, dimensions in decreasing order.
CountsByDim := function(dims)
    return List(Reversed(Set(dims)), d -> [ Number(dims, x -> x = d), d ]);
end;;

# Table 6 of [AAMR], including the one-dimensional module.
T6 := [ [67,144],[7,108],[10,96],[2,85],[6,72],[4,71],[4,61],[2,49],[10,48],[4,47],[6,37],[7,36],[4,35],[4,25],[2,23],[4,11],[1,1] ];;
ours := CountsByDim(List(allRes, r -> r.dim));;
Print("  computed (number, dimension): ", ours, "\n");
Print("  Table 6  (number, dimension): ", T6, "\n");
Verify("the 144 simple modules of this double are 144 weights: the numbers add up to 144 in both lists",
       Sum(ours, p -> p[1]) = 144 and Sum(T6, p -> p[1]) = 144);
Print("  pairs of the computed list that are not in Table 6: ", Difference(ours, T6), "\n");
Print("  pairs of Table 6 that are not in the computed list:  ", Difference(T6, ours), "\n");
Verify("the computed counts and Table 6 differ exactly in the dimensions 144, 108, 96, 48 and 36",
       Set(List(Difference(ours, T6), p -> p[2])) = [ 36, 48, 96, 108, 144 ] and Set(List(Difference(T6, ours), p -> p[2])) = [ 36, 48, 96, 108, 144 ]);

#############################################################################
##  [cell 175, markdown]
##
## **They do not agree**, and the reason is in the paper, not in the computation. The families $\mathfrak I_2,\dots,\mathfrak I_{10}$ are described in [AAMR, §0.4] twice: by the conditions (12) (first line of each family) and by an expanded list of the excluded values (second line).
## The two descriptions disagree for $\mathfrak I_4,\mathfrak I_5,\mathfrak I_7,\mathfrak I_9$; for instance the expanded list of $\mathfrak I_4$ is $\{\lambda_1^2\lambda_2=-1,\ \lambda_1\notin\{\pm1,\zeta^8,\zeta^{10},\zeta^4,\zeta^2\}\}$, which contains $(\zeta^3,1)$, a weight with $\lambda_2=1$ (so $\lambda_2\ne1$, required by the conditions, fails);
## the lists of $\mathfrak I_4,\mathfrak I_5,\mathfrak I_6$ are identical. The cell below counts the weights with the **expanded lists** (typed from the paper) and shows that this reproduces Table 6 **exactly**:
## Table 6 was evidently computed from the expanded lists. At the weights where the two descriptions differ, the computed dimension is the one of the family given by the conditions, as §17 above shows (all 144 weights agree with Table 1 when classified by (12)).
#############################################################################

# --- [cell 176, code] ---
# Membership in I_k (k = 2..10) by the expanded lists of [AAMR, section 0.4] (the second line of each family there).
UfoExpanded := function(k, l)
    local l1, l2, ex;
    l1 := l[1];  l2 := l[2];
    ex := [ 1, -1, zeta^8, zeta^10, zeta^4, zeta^2 ];
    if k = 2 then return l1 = 1 and not l2 in [ 1, zeta, zeta^4, zeta^7, zeta^3, zeta^9, -1, zeta^10 ]; fi;
    if k = 3 then return l1 = zeta^8 and not l2 in [ 1, -1, zeta^2, zeta^3, zeta^5, zeta^8, zeta^9, zeta^11 ]; fi;
    if k = 4 then return l1^2 * l2 = -1 and not l1 in ex; fi;
    if k = 5 then return l1^2 * l2 = zeta^10 and not l1 in ex; fi;
    if k = 6 then return l1^3 * l2^2 = -1 and not l1 in ex; fi;
    if k = 7 then return l1 * l2 = zeta and not l1 in [ 1, zeta^8, zeta, zeta^4, zeta^9 ]; fi;
    if k = 8 then return l1 * l2 = zeta^4 and not l1 in [ 1, zeta^8, zeta^4, zeta^2, -1, zeta^10 ]; fi;
    if k = 9 then return l1 * l2 = zeta^7 and not l1 in [ 1, zeta^8, zeta^7, zeta^4, zeta^11 ]; fi;
    return false;                       # I10 needs lambda1 not in G12: empty on mu_12^2
end;;

# The counts by the expanded lists: |I_k| for k = 2..10 by the lists, one point for each of I11..I47, and I1 = the rest.
expCount := List([2..10], k -> Number(allRes, r -> UfoExpanded(k, r.l)));;
expDims  := Concatenation( ListWithIdenticalEntries(144 - Sum(expCount) - 37, T1dim[1]),
                           Concatenation(List([2..10], k -> ListWithIdenticalEntries(expCount[k-1], T1dim[k]))),
                           T1dim{[11..47]} );;
Print("  sizes of I2, ..., I10 by the expanded lists: ", expCount, "   (by the conditions (12): ",
      List([2..10], k -> Number(allRes, r -> r.fam = k)), ")\n");
Verify("counting the families by the expanded lists of the paper reproduces Table 6 exactly", Length(expDims) = 144 and CountsByDim(expDims) = T6);

# --- [cell 177, code] ---
# The weights where the two descriptions of a family differ, with the computed dimension and the family given by the conditions.
Expo := x -> First([0..11], a -> zeta^a = x);;
for k in [2..10] do
    for r in allRes do
        if UfoExpanded(k, r.l) <> (r.fam = k) then
            if r.fam = k then
                Print("  I", k, ": (zeta^", Expo(r.l[1]), ", zeta^", Expo(r.l[2]), ") satisfies the conditions of I", k,
                      " but is not in the expanded list;  dim L = ", r.dim, "\n");
            else
                Print("  I", k, ": (zeta^", Expo(r.l[1]), ", zeta^", Expo(r.l[2]), ") is in the expanded list but, by the conditions, belongs to I", r.fam,
                      ";  dim L = ", r.dim, " (Table 1: I", r.fam, " has ", T1dim[r.fam], ")\n");
            fi;
        fi;
    od;
od;

#############################################################################
##  [cell 178, markdown]
##
## ## 18. What has and has not been checked
##
## **Checked here (exact arithmetic in $F=\mathbb Q(\zeta_{12})(q_{12})$, GAP + GBNP; $q_{12}$ is an indeterminate):**
##
## * the three relations of [AAMR, (5)] (with $E_1^3$ in place of the misprinted $E_1^2$) define an algebra of dimension $144$ with the Hilbert series of the PBW basis (13), and they define $\mathcal B(V)$ (skew derivations, §11); a search finds no other minimal relation up to total degree 14 (§9). All over $F$: for generic $q_{12}$.
## * the matrices of left multiplication by $x_1,x_2$ satisfy the relations, the grading, and give the regular representation; the matrices $y_i,K_i$ satisfy the module relations at five numerical weights (§12–13), with $q_{12}$ symbolic.
## * **$c(\beta)=C_0\,q_{12}^{-26}\,\kappa_1^{12}\kappa_2^8\,$Ш as an identity** of polynomials in $\kappa$ with coefficients in $F$, with Ш as printed in [AAMR, (10)] (§15). The dependence on $q_{12}$ is shown to be exactly the monomial $q_{12}^{-26}$. This also tests the dictionary $\kappa_i=\lambda_i$ of §13.
## * the symbolic matrices specialize, at eight numerical values of $q_{12}$, to those of an independent numerical computation, which satisfies the same checks (§14); the only denominators in the matrices $L$, $Y$, $P_d$, $P_d^{-1}$ are powers of $q_{12}$ (§14).
## * for the **47 families**: $\dim\mathsf L(\lambda)$, the maximal degree (unique, one-dimensional) and the family of $\mathsf L(\lambda)^\varphi$ agree with Table 1 (§16), with the ranks taken over $F$; $\dim\mathsf L(\lambda)$ also agrees at the eight numerical values of $q_{12}$; for the nine families of $\mathcal C_1$ the dimension of the maximal submodule agrees with the corollaries of [AAMR, §2].
## * for **all 144 weights of $\mu_{12}^2$**: $\dim\mathsf L(\lambda)$ is the value of Table 1 for the family given by the conditions (12), and $c(\lambda)=0\iff\dim\mathsf L(\lambda)<144$ (§17).
## * **Table 6 is not reproduced**, for a reason internal to the paper: it is computed from the expanded lists of the families, which disagree with the conditions (12) at the weights listed at the end of §17.
##
## **Not checked here:**
##
## * the behaviour at **special values** of $q_{12}$: a statement over $F$ holds for generic $q_{12}$, and a rank can drop at isolated values. Eight numerical values are checked (including $q_{12}=1$ and roots of unity), not all; the matrices themselves are defined for every nonzero $q_{12}$ (§14).
## * the dimension of $\mathsf L(\lambda)$ for weights outside the grid $\mu_{12}^2$ and the representatives of $\mathfrak I_1,\dots,\mathfrak I_{10}$: Table 1 is a theorem of [AAMR], and here it is tested on $47+144$ weights, not proved. (No weight of $\mu_{72}^2$ outside $\mu_{12}^2$ satisfies two conditions, §16, so outside $\mu_{12}^2$ only the families $\mathfrak I_1,\dots,\mathfrak I_{10}$ occur.)
## * the weights $\kappa$ as **indeterminates**: they are numerical here. The identity of §15 is proved by interpolation on a grid, which needs the bound $(12,8)$ on the degrees, explained there.
## * the **correctness of the recursion** in `SQG_SimpleQuotient` is argued in the text of §16 but the written proof is pending; what is verified here is that its output agrees with the published dimensions in all the cases above.
## * that $\mathsf V(\beta)$ is simple **iff** $c(\beta)\ne0$ is not used; what is checked is that $c(\lambda)=0\iff\dim\mathsf L(\lambda)<144$ on the 144 weights.
## * the dictionary of §13 is a hand computation; it is validated by §15–§17 (a wrong dictionary would not reproduce Ш), not proved by the code.
#############################################################################

#############################################################################
##  [cell 179, markdown]
##
## ## 19. Adapting the notebook to another Nichols algebra of diagonal type
##
## The structure is the one of §18 of the rank-4 notebook; what is specific to the algebra here is only:
##
## 1. **Diagram and field (§7).** `vertexLabels`, `edgeLabels`, the chosen entries, and the coefficient field (here $F=\mathbb Q(\zeta_{12})(q_{12})$, built with `Indeterminate(CF(12), "q12")`; a number field gives the numerical version).
## 2. **Root data (§8).** `rdeg`, `heights` (now different from $2$), `SQG_RootVectorsBy` and `SQG_RelsBy`. `SQG_PowerProduct(ops, r, e)` replaces the product of all root vectors once by the product of the powers $r_k^{e_k}$ (top element: $e_k=h_k-1$).
## 3. **Everything else is unchanged**: `FindRelations` (§9), `SQG_PBWExponents`, `PBWNormalForms`, `SQG_BlockBasis` (§10), `DerMat` and `SQG_StackedRanks` (§11), `LeftMat` (§12), `YMat` and `SQG_KMatrices` (§13), `TopScalar` (§15, with `topExp`), `SQG_SimpleQuotient` (§16).
## 4. In rank 4 `SQG_RootFactor` described the factors of $c(\beta)$ for heights $2$; for heights $>2$ the factors are those of the Heckenberger–Yamane determinant (as in [AAMR, (10)]) and are not guessed by the code: this notebook compares against the printed ones.
##
## The functions defined in this notebook beyond the rank-4 ones are `SQG_PowerProduct`, `SQG_RankMat`, `SQG_BaseMat`, `SQG_NullspaceMat`, `Same`, `ConstantValue`, `TopScalar`, `UfoRun`, `UfoSimple`, `UfoConditions`, `UfoFamily`, `UfoShapovalov`, `UfoPoly`, `UfoExpanded` (the `Ufo...` functions are specific to $\mathrm{ufo}(7)$).
#############################################################################
