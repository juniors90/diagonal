#############################################################################
##
##  GENERATED FILE - DO NOT EDIT BY HAND.
##  Source notebook: notebook/nichols_dim_1024_documented_sqg.ipynb
##  The file is regenerated with `make gap` (scripts/nb2g.py).
##
#############################################################################

#############################################################################
##  [cell 1, markdown]
##
## # A rank-4 Nichols algebra of dimension 1024 (type $A_4$ at $q=-1$) — parameters $q_{12},q_{23},q_{34}$ (GAP + GBNP)
##
## This notebook is the rank-4 counterpart of `nichols_dim_64_documented_sqg.ipynb`. It computes the **regular representation**
## of the Nichols algebra $\mathcal B(V)$ defined in §1, of dimension $2^{10}=1024$, **with $q_{12},q_{23},q_{34}$ indeterminates**: every number below is an
## element of the field of rational functions $\mathbb Q(q_{12},q_{23},q_{34})$. The other entries of the braiding are *not* parameters: $q_{21}=-q_{12}^{-1}$, $q_{32}=-q_{23}^{-1}$ and $q_{43}=-q_{34}^{-1}$
## are forced, and the three entries between vertices that are not joined are **fixed to $1$** (§7 explains why). A value of the parameters is plugged in only when (and if) it is needed.
#############################################################################

#############################################################################
##  [cell 2, markdown]
##
## The method is the one of the rank-2 and rank-3 notebooks (conventions, GBNP patch, skew derivations, PBW matrices, Verma module), written in the same general form: the functions receive the braiding matrix `qm`
## and the root data as arguments. What changes with the size ($1024$ basis vectors instead of $64$) is the organisation of the linear algebra:
##
## * every object is homogeneous for the $\mathbb Z^4$-grading, so the **change of basis is block diagonal** (291 blocks of size at most $24$, §10) and is never handled as a $1024\times1024$ matrix;
## * the matrices ($L_{x_i}$, $\partial_i$, $y_i$) have only one or two nonzero entries per column on average and are stored as **sparse matrices** (§6);
## * the PBW normal forms are computed **incrementally** (each one from the previous one), which is what makes the symbolic computation affordable (§10);
## * the $15$ defining relations are not taken from a table: they are **found by a search** by multidegree (§9) and then **proved** to define the Nichols algebra (§11).
#############################################################################

#############################################################################
##  [cell 3, markdown]
##
## The notebook does the following:
##
## 1. §5–8 sets up GBNP, the general tools (prefix `SQG_`, now including sparse matrices), the parameters and the braiding, the ten root vectors and the fifteen defining relations;
## 2. §9 computes a Gröbner basis, the dimension, the Hilbert series and the normal monomials, and shows by a search that these are the minimal relations (up to degree 8);
## 3. §10 builds the PBW basis, its normal forms and the block change of basis, and checks that it is a basis for **every** nonzero value of the parameters ($\det P$ is a unit);
## 4. §11 **proves by computation that the algebra defined by the relations is exactly $\mathcal B(V)$** (skew derivations, block by block);
## 5. §12 gives the **sparse matrices of left multiplication by $x_1,\dots,x_4$** in the PBW basis and checks them (relations, grading, regular representation);
## 6. §13 turns them into numerical matrices for any value of the parameters, cross-checked against a from-scratch computation;
## 7. §14–15 go to the **Verma module** $\mathsf V(\beta)=\mathcal B(V)\otimes\Bbbk_\beta$: the matrices of $y_1,\dots,y_4$ and $K_i$ with symbolic $\kappa_1,\dots,\kappa_4$, the product $y_{\mathrm{top}}x_{\mathrm{top}}$ and its closed form $c(\beta)$ with ten factors, with a numerical check for $q_{13},q_{24},q_{14}\neq1$;
## 8. §16 computes the simple quotient $\mathsf L(\beta)$ on a grid of $256$ weights and shows that each of the ten factors of $c(\beta)$ corresponds to one positive root;
## 9. §17 recomputes rank 3 with the same functions; §18 explains how to adapt the notebook and lists the functions.
#############################################################################

#############################################################################
##  [cell 4, markdown]
##
## ## 1. The braided vector space
##
## Let $V$ be a braided vector space of **diagonal type** with basis $x_1,x_2,x_3,x_4$ and braiding
## $$c(x_i\otimes x_j)=q_{ij}\,x_j\otimes x_i ,\qquad
## (q_{ij})=\begin{pmatrix}-1 & q_{12} & 1 & 1\\ -q_{12}^{-1} & -1 & q_{23} & 1\\ 1 & -q_{23}^{-1} & -1 & q_{34}\\ 1 & 1 & -q_{34}^{-1} & -1\end{pmatrix},$$
## that is, $q_{ii}=-1$, $q_{12}q_{21}=q_{23}q_{32}=q_{34}q_{43}=-1$, and $q_{ij}q_{ji}=1$ (in fact $q_{ij}=q_{ji}=1$) for $|i-j|\ge2$.
## ```
#############################################################################

#############################################################################
##  [cell 5, markdown]
##
## **Generalized Dynkin diagram** (Heckenberger): four vertices labelled $q_{ii}=-1$; the edges $1\!-\!2$, $2\!-\!3$ and $3\!-\!4$ are labelled $-1$; there is **no edge** between the other pairs of vertices.
## ```
##   -1          -1          -1          -1   vertex labels: q11 = q22 = q33 = q44 = -1
##    o-----------o-----------o-----------o
##    1    -1     2    -1     3    -1     4   edge labels: q12*q21 = q23*q32 = q34*q43 = -
## ```
#############################################################################

#############################################################################
##  [cell 6, markdown]
##
## ## 2. Name of this Nichols algebra
##
## * **Cartan type $A_4$ at $q=-1$.** A diagonal braiding is of Cartan type if $q_{ii}=q$ and $q_{ij}q_{ji}=q_{ii}^{a_{ij}}$ for a Cartan matrix $(a_{ij})$.
##   Here $q=-1$ (a root of unity of order $N=2$) and $(a_{ij})$ is the Cartan matrix of $A_4$. Hence $\mathcal B(V)\simeq u_q^{+}(\mathfrak{sl}_5)$ for $q=-1$:
##   the positive part of the (Lusztig) **small quantum group of $\mathfrak{sl}_5$** at a 2nd root of unity, and
##   $$\dim\mathcal B(V)=N^{|\Phi^+|}=2^{10}=1024 .$$
## * The dimension and the Hilbert series do **not** depend on the parameters: all braidings with the same $q_{ii}$ and the same $q_{ij}q_{ji}$ are twist-equivalent.
##   The *matrices* do depend on them, and that dependence is what this notebook computes.
## * The sequence of the notebooks is rank 2 (dimension $2^3=8$), rank 3 ($2^6=64$) and rank 4 ($2^{10}=1024$): the exponents are the numbers of positive roots of $A_2$, $A_3$, $A_4$.
#############################################################################

#############################################################################
##  [cell 7, markdown]
##
## ## 3. Structure
##
## * **Positive roots**, in a *convex order* (the one given by the reduced expression $w_0=s_1s_2s_3s_4\,s_1s_2s_3\,s_1s_2\,s_1$), with their root vectors,
##   where $\mathrm{ad}_c(x)(y)=xy-\chi(\deg x,\deg y)\,yx$ is the braided commutator and $\chi(a,b)=\prod_{i,j}q_{ij}^{a_ib_j}$:
##
## | root $\beta$ | multidegree | root vector $x_\beta$ |
## |---|---|---|
## | $\alpha_1$ | $(1,0,0,0)$ | $x_1$ |
## | $\alpha_1+\alpha_2$ | $(1,1,0,0)$ | $x_{12}=\mathrm{ad}_c(x_1)(x_2)$ |
## | $\alpha_1+\alpha_2+\alpha_3$ | $(1,1,1,0)$ | $x_{123}=\mathrm{ad}_c(x_1)(x_{23})$ |
## | $\alpha_1+\alpha_2+\alpha_3+\alpha_4$ | $(1,1,1,1)$ | $x_{1234}=\mathrm{ad}_c(x_1)(x_{234})$ |
## | $\alpha_2$ | $(0,1,0,0)$ | $x_2$ |
## | $\alpha_2+\alpha_3$ | $(0,1,1,0)$ | $x_{23}=\mathrm{ad}_c(x_2)(x_3)$ |
## | $\alpha_2+\alpha_3+\alpha_4$ | $(0,1,1,1)$ | $x_{234}=\mathrm{ad}_c(x_2)(x_{34})$ |
## | $\alpha_3$ | $(0,0,1,0)$ | $x_3$ |
## | $\alpha_3+\alpha_4$ | $(0,0,1,1)$ | $x_{34}=\mathrm{ad}_c(x_3)(x_4)$ |
## | $\alpha_4$ | $(0,0,0,1)$ | $x_4$ |
##
## * Since $q_{\beta\beta}=-1$ for the ten roots, every root vector has height 2: $x_\beta^2=0$.
## * **Defining relations** (fifteen, one in each of the multidegrees listed; they are *found* in §9 and *proved* sufficient in §11):
##
## | relation | multidegree |
## |---|---|
## | $x_1^2=0,\ x_2^2=0,\ x_3^2=0,\ x_4^2=0$ | $(2,0,0,0),\ (0,2,0,0),\ (0,0,2,0),\ (0,0,0,2)$ |
## | $x_1x_3-q_{13}x_3x_1=0,\quad x_1x_4-q_{14}x_4x_1=0,\quad x_2x_4-q_{24}x_4x_2=0$ (vertices not joined) | $(1,0,1,0),\ (1,0,0,1),\ (0,1,0,1)$ |
## | $x_{12}^2=0,\quad x_{23}^2=0,\quad x_{34}^2=0$ | $(2,2,0,0),\ (0,2,2,0),\ (0,0,2,2)$ |
## | $[x_{12},x_{23}]_c+2q_{12}\,x_2x_{123}=0$ and $[x_{23},x_{34}]_c+2q_{23}\,x_3x_{234}=0$ | $(1,2,1,0),\ (0,1,2,1)$ |
## | $x_{123}^2=0,\quad x_{234}^2=0$ | $(2,2,2,0),\ (0,2,2,2)$ |
## | $x_{1234}^2=0$ | $(2,2,2,2)$ |
##
##   The two relations of the fourth row are the one of rank 3 (§3 of the rank-3 notebook) written for the chains $1\!-\!2\!-\!3$ and $2\!-\!3\!-\!4$; they are **not** consequences of the others.
##   The other pairs of roots do not need a relation of their own (for instance there is none in multidegree $(1,2,1,1)$): the search of §9 shows it, and §11 proves that nothing is missing.
## * **PBW basis** (decreasing convex order, the analogue of $x_2^a x_{12}^b x_1^c$ of rank 2):
##   $$x_4^{e_{10}}\,x_{34}^{e_9}\,x_3^{e_8}\,x_{234}^{e_7}\,x_{23}^{e_6}\,x_2^{e_5}\,x_{1234}^{e_4}\,x_{123}^{e_3}\,x_{12}^{e_2}\,x_1^{e_1},\qquad e_k\in\{0,1\}\quad(1024\text{ elements}).$$
## * **Hilbert series** $(1+t)^4(1+t^2)^3(1+t^3)^2(1+t^4)=1+4t+9t^2+18t^3+31t^4+46t^5+64t^6+82t^7+96t^8+106t^9+110t^{10}+\cdots+t^{20}$ (palindromic):
##   the top degree is $20$, spanned by the product of all ten root vectors, of multidegree $(4,6,6,4)$.
## * $\mathbb Z^4$-grading: $\deg x_i=\varepsilon_i$.
#############################################################################

#############################################################################
##  [cell 8, markdown]
##
## ## 4. Conventions for the matrices
##
## The PBW elements are listed in the order of **increasing total degree, then multidegree, then exponent vector** $(e_1,\dots,e_{10})$ (lexicographic):
## the first one is $1$ and the last one (number 1024) is the top element $x_4x_{34}x_3x_{234}x_{23}x_2x_{1234}x_{123}x_{12}x_1$.
## The matrix $L_x$ of left multiplication by $x$ acts on **column** coordinate vectors: column $j$ of $L_x$ is the coordinate vector of $x\cdot e_j$.
##
## Two conventions are new with respect to rank 3:
##
## * **Blocks.** The basis vectors are grouped by multidegree. The change of basis $P$ between the normal monomials and the PBW elements, and its inverse, are lists of blocks (one per multidegree).
## * **Sparse matrices.** A matrix is a record `rec( n, cols )`; `cols[j] = [ rows, vals ]` lists the nonzero entries of column $j$ (rows in increasing order). A column is also used as a sparse vector. Every function that works with matrices
##   takes the *operations* `ops` as an argument (§6), so the very same formulas serve for polynomials and for sparse matrices.
##
## In the code, $q_{ij}$ is `qm[i][j]`, the indeterminates are `q12`, `q23`, `q34`, and the generators are the GBNP letters `1`, `2`, `3`, `4` (printed `x1`, `x2`, `x3`, `x4`).
#############################################################################

#############################################################################
##  [cell 9, markdown]
##
## ## 5. Setup: GBNP and a small patch
##
## **Loading.** `LoadPackage("GBNP")` loads the non-commutative Gröbner basis package.
##
## **The patch.** GBNP normalizes polynomials by dividing the *list of coefficients* by its first entry (`pol[2] / pol[2][1]` inside `MkMonicNP`); GAP defines
## "list divided by scalar" only for numbers, so with coefficients in $\mathbb Q(q_{12},q_{23},q_{34})$ GBNP stops with *"no method found for `/`"*.
## Multiplying by the inverse (`pol[2] * pol[2][1]^-1`) is the same operation and works over any field, so that single function is re-defined (as in the rank-2 and rank-3 notebooks).
## For rational coefficients the result is identical to the original.
#############################################################################

# --- [cell 10, code] ---
# Wider output, because entries such as -q12^-2 are wider than plain numbers.
SizeScreen([ 4096, 4096 ]);

# --- [cell 11, code] ---
# Load the non-commutative Groebner basis package.
if LoadPackage("GBNP") <> true then
    Error("The GAP package GBNP is not installed.");
fi;

# --- [cell 12, code] ---
# Patch: normalize a polynomial with  list * c^-1  instead of  list / c  (see the text above).
if IsBoundGlobal("MkMonicNP") then
    MakeReadWriteGlobal("MkMonicNP");
    UnbindGlobal("MkMonicNP");
fi;

# --- [cell 13, code] ---
BindGlobal("MkMonicNP", function(pol)
    if pol = [ [], [] ] then
        return pol;                                  # zero polynomial
    fi;
    if IsOne(pol[2][1]) then
        return pol;                                  # already monic
    fi;
    return [ pol[1], pol[2] * pol[2][1]^-1 ];        # divide by the first coefficient
end);;

# --- [cell 14, code] ---
# A tiny helper that prints a check and stops if it fails.
Verify := function(description, condition)
    Print("  ", description, ": ", condition, "\n");
    if condition <> true then
        Error("check failed: ", description);
    fi;
end;;

# --- [cell 15, code] ---
# Pretty-printing: generator 1 is shown as x1, generator 2 as x2, and so on.
GBNP.ConfigPrint("x1", "x2", "x3", "x4");;

#############################################################################
##  [cell 16, markdown]
##
## ## 6. General tools (they do not depend on GBNP, nor on the rank)
##
## The functions of this section carry the prefix `SQG_`: they use only GAP, never a GBNP function, and they take the braiding matrix `qm` as an argument,
## so they work for any number of generators. The first ones are the tools of the rank-3 notebook, unchanged.
##
## **Polynomials.** A non-commutative polynomial is a pair `[ monomials, coefficients ]`; a monomial is a list of generator indices (`[1,2]` is $x_1x_2$, and `[]` is the identity).
## `SQG_MulPoly` is the distributive product (concatenation of words, product of coefficients; no relation is applied), `SQG_AddPoly(p, r, c)` is $p+c\,r$,
## `SQG_Gen(i)` is the generator $x_i$, and `SQG_Product(list)` multiplies a list of polynomials from left to right.
#############################################################################

# --- [cell 17, code] ---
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

# p + c * r  (c a scalar).
SQG_AddPoly := function(p, r, c)
    return [ Concatenation(p[1], r[1]), Concatenation(p[2], List(r[2], z -> c * z)) ];
end;;

# The generator x_i as a polynomial, and the product of a list of polynomials (left to right).
SQG_Gen := i -> [ [ [i] ], [ 1 ] ];;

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
##  [cell 21, markdown]
##
## The same formulas are needed twice: for **polynomials** (to define the algebra) and for **matrices** (to check that the operators $L_x$, $Y_i$ satisfy the same relations).
## To write them only once, the operations are passed as a record `ops` with a product `ops.mul(a, b)` and a combination `ops.add(a, b, c)` $=a+c\,b$:
## `SQG_PolyOps` is the one of polynomials and `SQG_SpOps` (defined below) the one of sparse matrices.
## `SQG_AdCBy(ops, qm, x, a, y, b)` is the braided commutator $xy-\chi(a,b)\,yx$, and `SQG_AdC` is its version for polynomials.
#############################################################################

# --- [cell 22, code] ---
# The operations on polynomials:  mul(a, b) = a*b   and   add(a, b, c) = a + c*b.
SQG_PolyOps := rec( mul := SQG_MulPoly,
                    add := SQG_AddPoly );;

# Braided commutator x*y - chi(a,b) y*x of two elements of multidegrees a and b.
SQG_AdCBy := function(ops, qm, x, a, y, b)
    return ops.add(ops.mul(x, y), ops.mul(y, x), -SQG_Chi(qm, a, b));
end;;

# The version for polynomials.
SQG_AdC := function(qm, x, a, y, b)
    return SQG_AdCBy(SQG_PolyOps, qm, x, a, y, b);
end;;

#############################################################################
##  [cell 23, markdown]
##
## **Skew derivations.** The Nichols algebra is $T(V)/\mathcal J$, where $\mathcal J$ is the largest ideal such that $\partial_i(\mathcal J)\subseteq\mathcal J$ for the skew derivations
## $\partial_1,\dots,\partial_n$ (with $\partial_i(x_j)=\delta_{i,j}$):
## $$\partial_i(xy)=x\,\partial_i(y)+\partial_i(x)\,(g_i\cdot y),\qquad g_i\cdot x_j=q_{ij}\,x_j .$$
## On a monomial $a_1\cdots a_m$ this gives $\partial_i(a_1\cdots a_m)=\sum_{k:\ a_k=i} a_1\cdots a_{k-1}\ \big(\prod_{l>k}q_{i,a_l}\big)\ a_{k+1}\cdots a_m$ (the letter $a_k$ is removed).
## `SQG_RelationDegree(r, n)` returns the multidegree of a polynomial if all its monomials have the same one (and `fail` otherwise).
#############################################################################

# --- [cell 24, code] ---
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

# Multidegree of a word, and of a polynomial whose monomials all have the same one (fail otherwise).
SQG_MultiDegree := function(w, n)
    return List([1..n], i -> Number(w, a -> a = i));
end;;

SQG_RelationDegree := function(r, n)
    local degrees;
    degrees := Set(List(r[1], w -> SQG_MultiDegree(w, n)));
    if Length(degrees) = 1 then
        return degrees[1];
    fi;
    return fail;
end;;

#############################################################################
##  [cell 25, markdown]
##
## **Cancelling fractions.** GAP does not always cancel the common factors of multivariate rational functions (an entry equal to $1$ can be stored as `q23^2/q23^2`).
## `SQG_Cancel(f)` divides numerator and denominator by their gcd; the matrix functions below apply it to the entries they return, so that the printed entries are in lowest terms.
#############################################################################

# --- [cell 26, code] ---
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
##  [cell 27, markdown]
##
## **Sparse matrices.** The matrices of this notebook have $1024$ rows and columns but very few nonzero entries (about one or two per column on average for $L_{x_i}$, $\partial_i$ and $y_i$), so a dense `1024 x 1024` list of lists
## would be both slow (a product costs $10^9$ operations) and unreadable. A **sparse matrix** is a record `rec( n := size, cols := [ ... ] )` where `cols[j] = [ rows, vals ]` lists the nonzero entries of column $j$, with the rows in increasing order
## (a *column* is also a sparse vector).
##
## * `SQG_SpMul(a, b)`, `SQG_SpAdd(a, b, c)` $=a+c\,b$ and `SQG_SpOps` $=$ `rec(mul, add)`: the product, the combination and the operations record, so that `SQG_AdCBy`, `SQG_RootVectorsBy`, `SQG_RelsBy` (§8) work with sparse matrices exactly as with polynomials.
##   The entries that cancel are never stored.
## * `SQG_SpApply(M, v)` applies a matrix to a sparse vector; `SQG_SpIdentity`, `SQG_SpDiagonal`, `SQG_SpMap(M, f)` (apply `f` to each entry), `SQG_SpNnz` (number of nonzero entries), `SQG_SpIsZero`,
##   `SQG_SpGradedOK(M, d, degs)` (homogeneity of degree $d$), `SQG_SpBlock(M, rows, cols, zero)` (a dense submatrix) and `SQG_SpShow(M)` (prints the nonzero entries).
#############################################################################

# --- [cell 28, code] ---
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

# Product a*b: column j of the result is a applied to column j of b.
SQG_SpMul := function(a, b)
    local acc;
    acc := [];
    return rec( n := a.n, cols := List(b.cols, col -> SQG_SpCombine(col[2], List(col[1], k -> a.cols[k]), acc)) );
end;;

# a + c*b  (c a scalar).
SQG_SpAdd := function(a, b, c)
    local acc;
    acc := [];
    return rec( n := a.n, cols := List([1..a.n], j -> SQG_SpCombine([ 1, c ], [ a.cols[j], b.cols[j] ], acc)) );
end;;

# The operations on sparse matrices (the counterpart of SQG_PolyOps).
SQG_SpOps := rec( mul := SQG_SpMul,
                  add := SQG_SpAdd );;

# M applied to a sparse vector v = [rows, vals].
SQG_SpApply := function(M, v)
    return SQG_SpCombine(v[2], List(v[1], k -> M.cols[k]), []);
end;;

# --- [cell 29, code] ---
SQG_SpIdentity := function(n, one)
    return rec( n := n, cols := List([1..n], j -> [ [ j ], [ one ] ]) );
end;;

SQG_SpDiagonal := function(vals)
    return rec( n := Length(vals), cols := List([1..Length(vals)], j -> [ [ j ], [ vals[j] ] ]) );
end;;

# f applied to every nonzero entry (the entries that become zero are dropped).
SQG_SpMap := function(M, f)
    return rec( n := M.n, cols := List(M.cols, function(col)
        local vals, keep;
        vals := List(col[2], f);
        keep := Filtered([1..Length(vals)], t -> not IsZero(vals[t]));
        return [ col[1]{keep}, vals{keep} ];
    end) );
end;;

SQG_SpNnz    := M -> Sum(M.cols, col -> Length(col[1]));;
SQG_SpIsZero := M -> ForAll(M.cols, col -> Length(col[1]) = 0);;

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

# Print the nonzero entries as  (row,column) = value.
SQG_SpShow := function(M)
    local j, t;
    for j in [1..M.n] do
        for t in [1..Length(M.cols[j][1])] do
            Print("  (", M.cols[j][1][t], ",", j, ") = ", M.cols[j][2][t], "\n");
        od;
    od;
end;;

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

# --- [cell 30, code] ---
# Test of the sparse arithmetic against the dense one (two small matrices with symbolic entries).
tq   := Indeterminate(Rationals, "t");;
tD1  := [ [ 1, 0, tq, 0 ], [ 0, 0, 3, 0 ], [ 4, 0, 0, tq^-1 ], [ 0, 6, 0, 0 ] ];;
tD2  := [ [ 0, 7, 0, 0 ], [ 1, 0, 0, tq ], [ 0, 0, 0, 0 ], [ 3, 0, 0, 4 ] ];;
tS1  := SQG_SpFromDense(tD1);;  tS2 := SQG_SpFromDense(tD2);;
Verify("sparse product = dense product",
       IsZero(SQG_SpToDense(SQG_SpMul(tS1, tS2), 0 * tq) - tD1 * tD2));
Verify("sparse combination a + c b = dense one",
       IsZero(SQG_SpToDense(SQG_SpAdd(tS1, tS2, -tq), 0 * tq) - (tD1 - tq * tD2)));
tv := SQG_SpApply(tS1, [ [ 1, 3 ], [ 1, tq^-1 ] ]);;
tw := ListWithIdenticalEntries(4, 0 * tq);;
for tt in [1..Length(tv[1])] do
    tw[tv[1][tt]] := tv[2][tt];
od;
Verify("sparse matrix applied to a sparse vector = dense product", IsZero(tw - tD1 * [ 1, 0, tq^-1, 0 ]));
Verify("entries that cancel are not stored (a - a has no entries)", SQG_SpNnz(SQG_SpAdd(tS1, tS1, -1)) = 0);

#############################################################################
##  [cell 31, markdown]
##
## **Specialization.** `SQG_SpecializeEntry(x, indets, vals)` substitutes `vals` for the indeterminates `indets` in a rational function and `SQG_SpSpecialize(M, indets, vals)` does it for every entry of a sparse matrix.
## A zero numerator gives `0`; if a denominator vanishes, GAP's unreduced multivariate fractions are first simplified with a gcd, and a true pole is reported as an error.
#############################################################################

# --- [cell 32, code] ---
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

SQG_SpSpecialize := function(M, indets, vals)
    return SQG_SpMap(M, x -> SQG_SpecializeEntry(x, indets, vals));
end;;

#############################################################################
##  [cell 33, markdown]
##
## ## 7. The parameters and the braiding
##
## `q12`, `q23` and `q34` are **indeterminates over $\mathbb Q$**; all computations take place in $\mathbb Q(q_{12},q_{23},q_{34})$ (and, from §14 on, in the field with four more indeterminates $\kappa_i$).
## The diagram of §1 is encoded by the vertex labels, the edge labels and the six entries $q_{ij}$, $i<j$.
##
## **The three entries between vertices that are not joined, $q_{13},q_{24},q_{14}$, are fixed to $1$.** All braidings with the same diagram are twist-equivalent, so the dimension, the Hilbert series and the form of the relations do not depend on them; only the monomial factors that the matrices and $c(\beta)$ carry do.
## It is a choice of **cost**. Declaring them as indeterminates is *not only a change in this cell*: the lists of indeterminates in §13 and §16 and the closed forms of §15 and §17 would have to be extended as well, and on the machine where the notebook was developed
## the computation of the PBW normal forms of §10 alone took 448 s instead of 8 s. That variant was **not** run completely.
## What is checked instead is at the end of §15: at numerical values of all six entries, with $q_{13},q_{24},q_{14}\neq1$, the same functions give the same dimension, the same relations and the closed form of $c(\beta)$ with an extra monomial.
#############################################################################

# --- [cell 34, code] ---
# Number of generators and the three indeterminates; the entries between vertices that are not joined are fixed to 1.
n   := 4;;
q12 := Indeterminate(Rationals, "q12");;
q23 := Indeterminate(Rationals, "q23");;
q34 := Indeterminate(Rationals, "q34");;
q13 := 1;;  q24 := 1;;  q14 := 1;;

# --- [cell 35, code] ---
# The diagram of section 1:  vertex labels q_ii, edge labels q_ij q_ji (i < j) and the chosen entries q_ij (i < j).
vertexLabels := [ -1, -1, -1, -1 ];;
edgeLabels   := [ [ 0, -1,  1,  1 ],
                  [ 0,  0, -1,  1 ],
                  [ 0,  0,  0, -1 ],
                  [ 0,  0,  0,  0 ] ];;
upperEntries := [ [ 0, q12, q13, q14 ],
                  [ 0,  0,  q23, q24 ],
                  [ 0,  0,  0,   q34 ],
                  [ 0,  0,  0,   0   ] ];;

# The braiding matrix (q_ij).
qm := SQG_BraidingFromDiagram(vertexLabels, edgeLabels, upperEntries);;

# --- [cell 36, code] ---
Display(qm);
Verify("q12 q21 = -1", IsZero(qm[1][2] * qm[2][1] + 1));
Verify("q23 q32 = -1", IsZero(qm[2][3] * qm[3][2] + 1));
Verify("q34 q43 = -1", IsZero(qm[3][4] * qm[4][3] + 1));
Verify("q13 q31 = q24 q42 = q14 q41 = 1",
       IsZero(qm[1][3] * qm[3][1] - 1) and IsZero(qm[2][4] * qm[4][2] - 1) and IsZero(qm[1][4] * qm[4][1] - 1));

#############################################################################
##  [cell 37, markdown]
##
## ## 8. Root vectors and defining relations
##
## The list of root multidegrees `rdeg`, the heights, and the two functions `SQG_RootVectorsBy` and `SQG_RelsBy` are the **only part of the notebook that is specific to this algebra**
## (see §18): everything else takes them as data. `SQG_RootVectorsBy(ops, qm, g)` returns the ten root vectors in convex order $(x_1,x_{12},x_{123},x_{1234},x_2,x_{23},x_{234},x_3,x_{34},x_4)$ from the list `g` of the four generators,
## and `SQG_RelsBy(ops, qm, r)` returns the fifteen defining relations of §3 from the list `r` of root vectors. With `SQG_PolyOps` they give polynomials of the free algebra (`SQG_RootVectors`, `SQG_RelsOf`);
## with `SQG_SpOps` they are evaluated on sparse matrices (§12, §15).
#############################################################################

# --- [cell 38, code] ---
# Multidegrees of the positive roots (convex order) and the heights of the root vectors (x_beta^2 = 0).
rdeg    := [ [1,0,0,0], [1,1,0,0], [1,1,1,0], [1,1,1,1], [0,1,0,0], [0,1,1,0], [0,1,1,1], [0,0,1,0], [0,0,1,1], [0,0,0,1] ];;
heights := ListWithIdenticalEntries(10, 2);;

# The root vectors x1, x12, x123, x1234, x2, x23, x234, x3, x34, x4 (convex order) from the generators g = [g1, g2, g3, g4].
SQG_RootVectorsBy := function(ops, qm, g)
    local g12, g23, g34, g123, g234, g1234;
    g12   := SQG_AdCBy(ops, qm, g[1], [1,0,0,0], g[2],  [0,1,0,0]);       # ad_c(x1)(x2)
    g23   := SQG_AdCBy(ops, qm, g[2], [0,1,0,0], g[3],  [0,0,1,0]);       # ad_c(x2)(x3)
    g34   := SQG_AdCBy(ops, qm, g[3], [0,0,1,0], g[4],  [0,0,0,1]);       # ad_c(x3)(x4)
    g123  := SQG_AdCBy(ops, qm, g[1], [1,0,0,0], g23,   [0,1,1,0]);       # ad_c(x1)(x23)
    g234  := SQG_AdCBy(ops, qm, g[2], [0,1,0,0], g34,   [0,0,1,1]);       # ad_c(x2)(x34)
    g1234 := SQG_AdCBy(ops, qm, g[1], [1,0,0,0], g234,  [0,1,1,1]);       # ad_c(x1)(x234)
    return [ g[1], g12, g123, g1234, g[2], g23, g234, g[3], g34, g[4] ];
end;;

# --- [cell 39, code] ---
# The fifteen defining relations (listed by increasing multidegree) from the list r = [ x1, x12, x123, x1234, x2, x23, x234, x3, x34, x4 ].
SQG_RelsBy := function(ops, qm, r)
    local sq;
    sq := a -> ops.mul(a, a);
    return [ sq(r[1]), sq(r[5]), sq(r[8]), sq(r[10]),                          # x1^2, x2^2, x3^2, x4^2
             SQG_AdCBy(ops, qm, r[1], [1,0,0,0], r[8],  [0,0,1,0]),            # x1 x3 - q13 x3 x1
             SQG_AdCBy(ops, qm, r[1], [1,0,0,0], r[10], [0,0,0,1]),            # x1 x4 - q14 x4 x1
             SQG_AdCBy(ops, qm, r[5], [0,1,0,0], r[10], [0,0,0,1]),            # x2 x4 - q24 x4 x2
             sq(r[2]), sq(r[6]), sq(r[9]),                                     # x12^2, x23^2, x34^2
             ops.add(SQG_AdCBy(ops, qm, r[2], [1,1,0,0], r[6], [0,1,1,0]),     # [x12, x23]_c + 2 q12 x2 x123
                     ops.mul(r[5], r[3]), 2 * qm[1][2]),
             ops.add(SQG_AdCBy(ops, qm, r[6], [0,1,1,0], r[9], [0,0,1,1]),     # [x23, x34]_c + 2 q23 x3 x234
                     ops.mul(r[8], r[7]), 2 * qm[2][3]),
             sq(r[3]), sq(r[7]),                                               # x123^2, x234^2
             sq(r[4]) ];                                                       # x1234^2
end;;

# The versions for polynomials of the free algebra.
SQG_RootVectors := qm -> SQG_RootVectorsBy(SQG_PolyOps, qm, List([1..4], SQG_Gen));;
SQG_RelsOf      := qm -> SQG_RelsBy(SQG_PolyOps, qm, SQG_RootVectors(qm));;

# --- [cell 40, code] ---
roots := SQG_RootVectors(qm);;
rels  := SQG_RelsOf(qm);;

rootNames := [ "x1", "x12", "x123", "x1234", "x2", "x23", "x234", "x3", "x34", "x4" ];;
for k in [1..10] do
    Print("  ", rootNames[k], " = ");  PrintNP(roots[k]);  Print("\n");
od;

# --- [cell 41, code] ---
Verify("q_beta,beta = -1 for the ten positive roots", ForAll(rdeg, b -> IsZero(SQG_Chi(qm, b, b) + 1)));
Verify("each relation is homogeneous (all its monomials have one multidegree)",
       ForAll(rels, r -> SQG_RelationDegree(r, n) <> fail));
Print("  multidegrees of the fifteen relations: ", List(rels, r -> SQG_RelationDegree(r, n)), "\n");

#############################################################################
##  [cell 42, markdown]
##
## ## 9. Gröbner basis, dimension, Hilbert series and normal monomials
##
## `SGrobner` computes a (reduced) Gröbner basis of the ideal generated by the relations for the length-lexicographic order with $x_1<x_2<x_3<x_4$.
## The data of the algebra $\mathbb Q(q_{12},q_{23},q_{34})\langle x_1,\dots,x_4\rangle/I$ (the Gröbner basis `GB`, the normal monomials `B`, the dimension `dim`
## and the `one` of the coefficient field) is bundled **by hand** into a record `A`, so that the later functions (`NormalCoords`, `LeftMat`, ...) work for *any* quotient algebra.
## The three GBNP calls (`SGrobner`, `BaseQA`, `DimQA`) appear explicitly in one cell; everything after it only reads the record `A`.
#############################################################################

# --- [cell 43, code] ---
# Build the quotient data inline.
#   GB  : reduced Groebner basis of the relations.
#   B   : normal monomials (BaseQA with degree bound 0 means "all normal monomials"; the quotient must be finite-dimensional).
#   one : the "one" of the coefficient field (used to put every coordinate in that field).
GB := SGrobner(rels);;
B  := List(BaseQA(GB, n, 0), p -> p[1][1]);;
A  := rec( GB := GB, B := B, dim := DimQA(GB, n), one := One(q12) );;

# --- [cell 44, code] ---
Print("Groebner basis (", Length(A.GB), " elements):\n");
PrintNPList(A.GB);
Print("\nDimension of the Nichols algebra = ", A.dim, "\n");

# Hilbert series: number of normal monomials of each degree.
hilb := List([0..Maximum(List(A.B, Length))], d -> Number(A.B, m -> Length(m) = d));;
Print("Dimension by degree (0,1,2,...): ", hilb, "\n");

#############################################################################
##  [cell 45, markdown]
##
## The leading monomials of the Gröbner basis are
## $$\begin{aligned}&x_1^2,\ x_2^2,\ x_3x_1,\ x_3^2,\ x_4x_1,\ x_4x_2,\ x_4^2,\\ &x_2x_1x_2x_1,\ x_3x_2x_1x_2,\ x_3x_2x_3x_2,\ x_4x_3x_2x_3,\ x_4x_3x_4x_3,\ x_4x_3x_2x_1x_3,\\ &x_4x_3x_2x_4x_3x_2,\ x_3x_2x_1x_3x_2x_1,\ x_4x_3x_2x_1x_4x_3x_2x_1,\end{aligned}$$
## and the normal monomials are the words that contain none of them (the first seven are the leading monomials of the quadratic relations, the others come from the relations of higher degree).
## The expected Hilbert series is the product $\prod_{\beta\in\Phi^+}(1+t^{|\beta|})$, computed by `SQG_PBWHilbert(lengths, heights)` (the product of $1+t^{|\beta|}+\dots+t^{(h_\beta-1)|\beta|}$).
#############################################################################

# --- [cell 46, code] ---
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

# --- [cell 47, code] ---
Verify("dim = 1024", A.dim = 1024);
Verify("Groebner basis: 16 elements with the sixteen leading monomials listed above",
       Length(A.GB) = 16 and Set(List(A.GB, g -> g[1][1])) = Set([ [1,1], [2,2], [3,1], [3,3], [4,1], [4,2], [4,4],
              [2,1,2,1], [3,2,1,2], [3,2,3,2], [4,3,2,3], [4,3,4,3], [4,3,2,1,3],
              [4,3,2,4,3,2], [3,2,1,3,2,1], [4,3,2,1,4,3,2,1] ]));
Verify("Hilbert series = prod (1 + t^|beta|) over the ten positive roots",
       hilb = SQG_PBWHilbert(List(rdeg, Sum), heights));
Verify("Hilbert series = [1,4,9,18,31,46,64,82,96,106,110,106,96,82,64,46,31,18,9,4,1]",
       hilb = [1,4,9,18,31,46,64,82,96,106,110,106,96,82,64,46,31,18,9,4,1]);

#############################################################################
##  [cell 48, markdown]
##
## ### Where do the fifteen relations come from? A search by multidegree
##
## In rank 3 the relations were taken from the literature and §9 of the rank-3 notebook showed that one of them cannot be omitted. Here the relations are **searched**: `FindRelations(qm, n, field, maxdeg, bound)` goes through the multidegrees $d\in\{0,\dots,\mathrm{bound}\}^n$ of total degree
## $2,\dots,\mathrm{maxdeg}$ in increasing order. Let $Q$ be the quotient of the free algebra by the relations found so far. In multidegree $d$ the Nichols algebra is the image of $Q_d$ under $x\mapsto(\partial_1x,\dots,\partial_nx)\in\bigoplus_i Q_{d-\varepsilon_i}$
## (because $\mathcal J$ is the largest ideal stable under the derivations, §11); hence the **kernel** of this map is exactly the space of new relations in degree $d$. Its elements are added to the list and the Gröbner basis is updated (truncated at degree `maxdeg`).
## The function uses GBNP (`SGrobnerTrunc`, `StrongNormalFormNP`) and exact arithmetic over the given field; it is run here at numerical values of the parameters, $(q_{12},q_{23},q_{34})=(2,3,5)$.
#############################################################################

# --- [cell 49, code] ---
# The words of multidegree d that are normal for the leading monomials lms.
NormalWordsOfDegree := function(lms, d)
    local mset;
    mset := Concatenation(List([1..Length(d)], i -> ListWithIdenticalEntries(d[i], i)));
    return Filtered(PermutationsList(mset), w -> not ForAny(lms, mon ->
               ForAny([1..Length(w) - Length(mon) + 1], k -> w{[k..k + Length(mon) - 1]} = mon)));
end;;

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
        kernel := NullspaceMat(M);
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

# --- [cell 50, code] ---
# Numerical values of the parameters (q12, q23, q34) = (2, 3, 5).
qmNum   := SQG_BraidingFromDiagram(vertexLabels, edgeLabels, [ [0, 2, 1, 1], [0, 0, 3, 1], [0, 0, 0, 5], [0, 0, 0, 0] ]);;
relsNum := SQG_RelsOf(qmNum);;

# The search: multidegrees with entries <= 2 and total degree <= 8 (76 multidegrees).
foundRels := FindRelations(qmNum, n, Rationals, 8, 2);;

# --- [cell 51, code] ---
Print("  number of relations found: ", Length(foundRels), "\n");
GBfound := SGrobner(foundRels);;
GBnum   := SGrobner(relsNum);;
Verify("the search finds fifteen relations, one in each multidegree of the list of section 8",
       Length(foundRels) = 15 and Set(List(foundRels, r -> SQG_RelationDegree(r, n))) = Set(List(rels, r -> SQG_RelationDegree(r, n))));
Verify("the relations of section 8 lie in the ideal generated by the relations found by the search",
       ForAll(relsNum, r -> StrongNormalFormNP(r, GBfound)[1] = []));
Verify("the relations found by the search lie in the ideal generated by the relations of section 8",
       ForAll(foundRels, r -> StrongNormalFormNP(r, GBnum)[1] = []));

#############################################################################
##  [cell 52, markdown]
##
## The search covers multidegrees with entries at most $2$ and total degree at most $8$ (the degree of $x_{1234}^2$); it shows that in that range there are **no other minimal relations**, in particular none in multidegree $(1,2,1,1)$, $(1,1,2,1)$ or $(1,2,2,1)$,
## and that each of the fifteen relations is really needed (each one is a *new* relation in its multidegree). That the fifteen relations define the whole Nichols algebra (no relation in higher degree) is proved in §11.
#############################################################################

#############################################################################
##  [cell 53, markdown]
##
## ## 10. The PBW basis, its normal forms and the change of coordinates
##
## For the exponent vectors $e=(e_1,\dots,e_{10})$, $0\le e_k<h_k$ (here $h_k=2$), the PBW element is $x_{\beta_{10}}^{e_{10}}\cdots x_{\beta_1}^{e_1}$ (decreasing convex order).
## `SQG_PBWExponents` lists the exponent vectors sorted as in §4, `SQG_PBWDegree` gives the multidegree $\sum_k e_k\beta_k$ and `SQG_PBWElement` builds the polynomial (the product of the root vectors, **before** applying any relation: up to $1024$ words).
#############################################################################

# --- [cell 54, code] ---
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

# --- [cell 55, code] ---
pbwExps  := SQG_PBWExponents(heights, rdeg);;
degs     := List(pbwExps, e -> SQG_PBWDegree(e, rdeg));;          # Z^4-degrees of the basis vectors
pbw      := List(pbwExps, e -> SQG_PBWElement(e, roots));;
pbwNames := List(pbwExps, e -> SQG_PBWName(e, rootNames));;

Print("  first 12 basis elements: ", pbwNames{[1..12]}, "\n");
Print("  last 3 basis elements:   ", pbwNames{[1022..1024]}, "\n");
Print("  words of the PBW polynomials: ", Sum(pbw, p -> Length(p[1])), " in total, at most ", Maximum(List(pbw, p -> Length(p[1]))), " in one element\n");

# --- [cell 56, code] ---
Verify("1024 PBW elements; the first is 1 and the last is x4 x34 x3 x234 x23 x2 x1234 x123 x12 x1",
       Length(pbw) = 1024 and pbwExps[1] = ListWithIdenticalEntries(10, 0) and pbwExps[1024] = ListWithIdenticalEntries(10, 1));
Verify("each PBW element is homogeneous of the multidegree sum e_k beta_k",
       ForAll([1..1024], i -> SQG_RelationDegree(pbw[i], n) = degs[i]));

#############################################################################
##  [cell 57, markdown]
##
## ### Normal forms and blocks
##
## Reducing each of the $1024$ PBW polynomials (up to $1024$ words of length up to $20$) modulo the Gröbner basis is the expensive step. It is avoided with the observation that
## $$x_{\beta_k}\cdot(\text{PBW element with the factor }x_{\beta_k}\text{ removed})$$
## is the PBW element, so its normal form is the normal form of $x_{\beta_k}$ times the **already reduced** previous element (a polynomial with at most $23$ terms), where $\beta_k$ is the root of largest index in the element.
## `PBWNormalForms(A, roots, exps)` does this, going through the list in order (the removed element always comes earlier in the list because it has smaller total degree). It uses GBNP (`StrongNormalFormNP`), hence no prefix.
## The result is *the same class modulo the ideal*; the cell below compares it with the direct reduction of the PBW polynomial for the $351$ elements of degree $\le8$ and for the top element.
##
## Next, the **change-of-basis matrix** $P$ (row $i$ = coordinates of the $i$-th PBW element in the normal monomials) is homogeneous: it is the direct sum of the blocks $P_d$, one per multidegree $d$, which are square
## because the PBW elements and the normal monomials have the same Hilbert series by multidegree (checked). `SQG_BlockBasis(A, nfs, degs)` builds the blocks, and `SQG_BlockInverses(PB)` their inverses (in lowest terms), also stored as sparse rows.
## Then $\det P=\prod_d\det P_d$ and $P^{-1}=\bigoplus_d P_d^{-1}$. The record `PB` carries everything the matrix functions need.
#############################################################################

# --- [cell 58, code] ---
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

# --- [cell 59, code] ---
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

# --- [cell 60, code] ---
nfs := PBWNormalForms(A, roots, pbwExps);;
PB  := SQG_BlockBasis(A, nfs, degs);;
Print("  multidegrees: ", Length(PB.ds), "; sizes of the blocks (size, how many): ", Collected(List(PB.J, Length)), "\n");
Print("  largest block: multidegree ", First(PB.ds, d -> Length(PB.J[Position(PB.ds, d)]) = 24), ", 24 elements\n");

# --- [cell 61, code] ---
Verify("PBW elements and normal monomials have the same number of elements in each of the 291 multidegrees",
       Length(PB.ds) = 291 and ForAll([1..Length(PB.ds)], b -> Length(PB.J[b]) = Length(PB.W[b])));
Verify("the incremental normal forms agree with the direct reduction (351 elements of degree <= 8 and the top element)",
       ForAll(Filtered([1..1024], j -> Sum(degs[j]) <= 8 or j = 1024),
              j -> IsZero(NormalCoords(A, pbw[j]) - NormalCoords(A, nfs[j]))));

#############################################################################
##  [cell 62, markdown]
##
## **The PBW elements are a basis for every nonzero value of the parameters.** Over $\mathbb Q(q_{12},q_{23},q_{34})$ the 1024 elements are a basis iff $\det P\neq0$; they are a basis for
## **every** specialization $q_{12},q_{23},q_{34}\neq0$ exactly when $\det P$ is a unit of the Laurent ring $\mathbb Z[q_{12}^{\pm1},q_{23}^{\pm1},q_{34}^{\pm1}]$, i.e. $\pm$ a monomial.
## `SQG_IsLaurentUnit(f)` tests that.
#############################################################################

# --- [cell 63, code] ---
# f is a unit of the Laurent ring: numerator and denominator are monomials with coefficient 1 or -1.
SQG_IsLaurentUnit := function(f)
    local parts;
    if not IsRationalFunction(f) then
        return f in [ 1, -1 ];
    fi;
    parts := List([ NumeratorOfRationalFunction(f), DenominatorOfRationalFunction(f) ], ExtRepPolynomialRatFun);
    return ForAll(parts, e -> Length(e) = 2 and e[2] in [ 1, -1 ]);
end;;

# Every entry has a monomial denominator: the entry is a Laurent polynomial (no pole at nonzero values of the parameters).
SQG_IsLaurent := function(f)
    if not IsRationalFunction(f) then
        return true;
    fi;
    return Length(ExtRepPolynomialRatFun(DenominatorOfRationalFunction(f))) = 2;
end;;

# --- [cell 64, code] ---
detP := Product(PB.P, DeterminantMat);;
Print("det P = ", detP, "\n");
Verify("det P is a unit of the Laurent ring Z[q12^+-1, q23^+-1, q34^+-1]", SQG_IsLaurentUnit(detP));
Print("  => the 1024 PBW elements are a basis of B(V) for all q12, q23, q34 <> 0.\n");
PB := SQG_BlockInverses(PB);;

#############################################################################
##  [cell 65, markdown]
##
## ## 11. The algebra defined by the relations *is* $\mathcal B(V)$ (check with skew derivations)
##
## Let $I$ be the ideal generated by the fifteen relations, $Q=T(V)/I$ (the algebra of dimension 1024 computed above) and $\mathcal J$ the Nichols ideal, so $\mathcal B(V)=T(V)/\mathcal J$.
## Two facts prove $I=\mathcal J$ (the notebook computes both):
##
## * **(a) $I\subseteq\mathcal J$.** $\mathcal J$ is characterized by: $x\in\mathcal J^m$ ($m\ge2$) iff $\partial_i(x)\in\mathcal J^{m-1}$ for every $i$. The relations are homogeneous
##   and $\partial_i(axb)=a\,\partial_i(x\,\cdot)+\partial_i(a)\,(g_i\cdot xb)$, so $\partial_i(I)\subseteq I$ as soon as $\partial_i(r)\in I$ for each *generator* $r$ of $I$; then induction on the degree gives $I\subseteq\mathcal J$.
##   In the computation: the normal form of $\partial_i(r)$ is $0$ for the fifteen relations and the four derivations.
## * **(b) $\mathcal J\subseteq I$.** The derivations descend to $Q$ by (a). In $Q$ the image $\mathcal J/I$ is a graded ideal stable under all $\partial_i$; if it were nonzero, an element $x\neq0$ of minimal positive degree in it would satisfy
##   $\partial_i(x)\in(\mathcal J/I)^{m-1}=0$ for all $i$. But the joint kernel of $\partial_1,\dots,\partial_4$ on $Q$ is $\Bbbk\cdot1$ (degree 0): in **every** multidegree $d\neq0$ the stacked matrix of the four derivations
##   (a map from the $\dim Q_d$-dimensional space $Q_d$ to $\bigoplus_i Q_{d-\varepsilon_i}$) is injective, so the sum of the ranks over the 290 multidegrees $d\neq0$ is $\dim Q-1=1023$.
##
## The matrices are computed by one general function: `ActionMat(A, PB, act)` is the sparse matrix, in the PBW basis, of the linear map that sends a polynomial `p` to `act(p)` and is homogeneous of some degree.
## Column $j$ is obtained by applying `act` to the reduced PBW polynomial $j$, reducing modulo the Gröbner basis, and multiplying by the inverse block $P_d^{-1}$ (column convention of §4).
## `DerMat(A, PB, i, qm)` is the matrix of $\partial_i$; `LeftMat` (§12) and `YMat` (§14) are the same function with another `act`. They use GBNP (`StrongNormalFormNP`), hence no prefix.
#############################################################################

# --- [cell 66, code] ---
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

# --- [cell 67, code] ---
# (a)  d_i(r) = 0 in the quotient, for every relation r and every i.
for k in [1..Length(rels)] do
    Verify(Concatenation("relation ", String(k), ", multidegree ", String(SQG_RelationDegree(rels[k], n)),
                         ": d_1(r), ..., d_4(r) vanish in the quotient"),
           ForAll([1..n], i -> IsZero(NormalCoords(A, SQG_SkewDer(i, rels[k], qm)))));
od;

#############################################################################
##  [cell 68, markdown]
##
## For (b) the stacked matrix of the derivations is **never formed as a whole**: `SQG_StackedRanks(D, PB, zero)` returns, for each multidegree $d$, the rank of the dense block obtained by stacking the blocks of $\partial_1,\dots,\partial_4$ on the vectors of degree $d$.
## The blocks are small ($\le 24$ columns), so the rank is computed **symbolically**, in $\mathbb Q(q_{12},q_{23},q_{34})$.
#############################################################################

# --- [cell 69, code] ---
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
            Add(ranks, RankMat(S));
        fi;
    od;
    return ranks;
end;;

# --- [cell 70, code] ---
# (b)  the stacked derivations are injective in every multidegree d <> 0.
D := List([1..n], i -> DerMat(A, PB, i, qm));;
Print("  nonzero entries of d_1, ..., d_4 (each matrix is 1024 x 1024): ", List(D, SQG_SpNnz), "\n");
Verify("d_i lowers the Z^4-degree by e_i (i = 1,2,3,4)",
       ForAll([1..n], i -> SQG_SpGradedOK(D[i], -IdentityMat(n)[i], degs)));
ranksD := SQG_StackedRanks(D, PB, 0 * A.one);;
Print("  sum of the ranks over the multidegrees = ", Sum(ranksD), "\n");
Verify("in every multidegree d <> 0 the stacked derivations are injective (rank = number of basis vectors of degree d)",
       ForAll([1..Length(PB.ds)], b -> Sum(PB.ds[b]) = 0 or ranksD[b] = Length(PB.J[b])));
Verify("rank = dim - 1 = 1023: the common kernel of the derivations is the constants", Sum(ranksD) = A.dim - 1);
Print("  => the Nichols ideal is generated by the fifteen relations: B(V) = T(V)/I has dimension 1024.\n");

#############################################################################
##  [cell 71, markdown]
##
## ## 12. Matrices of left multiplication by $x_1,\dots,x_4$ in the PBW basis
##
## `LeftMat(A, PB, x)` returns the sparse matrix of $y\mapsto x\,y$ in the PBW basis, with the column convention of §4: it is `ActionMat` with the map $p\mapsto x\,p$ (the product of polynomials followed by the reduction modulo the Gröbner basis).
#############################################################################

# --- [cell 72, code] ---
# Sparse matrix of  y -> x*y  in the PBW basis (column j = coordinates of x * basis[j]).
LeftMat := function(A, PB, x)
    return ActionMat(A, PB, p -> SQG_MulPoly(x, p));
end;;

# --- [cell 73, code] ---
L := List([1..n], i -> LeftMat(A, PB, SQG_Gen(i)));;

Print("  nonzero entries of L_x1, ..., L_x4 (each matrix is 1024 x 1024): ", List(L, SQG_SpNnz), "\n");
Verify("every nonzero entry of L_x1, ..., L_x4 is a unit of the Laurent ring (plus or minus a monomial in q12, q23, q34)",
       ForAll(L, M -> ForAll(Concatenation(List(M.cols, col -> col[2])), SQG_IsLaurentUnit)));

# The distinct entries (the value and how many times it occurs).
for i in [1..n] do
    Print("\nDistinct entries of L_x", i, ":\n");
    for c in Collected(Concatenation(List(L[i].cols, col -> col[2]))) do
        Print("  ", c[1], "    (", c[2], " times)\n");
    od;
od;

#############################################################################
##  [cell 74, markdown]
##
## ### Checks (all identities hold in $\mathbb Q(q_{12},q_{23},q_{34})$, i.e. for every nonzero value of the parameters)
##
## * the operators of the root vectors are the braided commutators of the $L_{x_i}$ (computed with `SQG_RootVectorsBy` and `SQG_SpOps`) and agree with `LeftMat` of the root-vector polynomials (checked for $x_{12}$ and for $x_{1234}$, the shortest and the longest);
## * the **fifteen defining relations hold for the matrices** (`SQG_RelsBy` with `SQG_SpOps`);
## * the matrices respect the $\mathbb Z^4$-grading: $L_{x_\beta}$ raises the degree by $\beta$;
## * the top element $x_4x_{34}x_3x_{234}x_{23}x_2x_{1234}x_{123}x_{12}x_1$ acts as the matrix unit $E_{1024,1}$;
## * **regular representation**: applying the root matrices to $e_1=1$ in the order of the PBW product gives back every basis vector $e_i$. Hence $x\mapsto L_x$ is faithful.
##   It is an algebra homomorphism because the multiplication is associative.
#############################################################################

# --- [cell 75, code] ---
# Matrices of the ten root vectors (convex order), from the four generators.
Lroot := SQG_RootVectorsBy(SQG_SpOps, qm, L);;
Print("  nonzero entries of the ten root matrices: ", List(Lroot, SQG_SpNnz), "\n");
Verify("L_{x12} and L_{x1234} (braided commutators of the L_i) = LeftMat of the root-vector polynomials",
       ForAll([2, 4], k -> SQG_SpIsZero(SQG_SpAdd(Lroot[k], LeftMat(A, PB, roots[k]), -1))));

# --- [cell 76, code] ---
# The fifteen defining relations, evaluated on the matrices.
relMats := SQG_RelsBy(SQG_SpOps, qm, Lroot);;
for k in [1..Length(relMats)] do
    Verify(Concatenation("relation ", String(k), " (multidegree ", String(SQG_RelationDegree(rels[k], n)), ") holds for the matrices"),
           SQG_SpIsZero(relMats[k]));
od;

# --- [cell 77, code] ---
# Grading.
for k in [1..10] do
    Verify(Concatenation("L_", rootNames[k], " has degree ", String(rdeg[k])), SQG_SpGradedOK(Lroot[k], rdeg[k], degs));
od;

# --- [cell 78, code] ---
# The top element (degree 20) acts as E_{1024,1}.
SQG_DecreasingProduct := function(ops, r)
    local result, k;
    result := r[Length(r)];
    for k in Reversed([1..Length(r) - 1]) do
        result := ops.mul(result, r[k]);
    od;
    return result;
end;;

Ltop := SQG_DecreasingProduct(SQG_SpOps, Lroot);;
Verify("L_{x4 x34 x3 x234 x23 x2 x1234 x123 x12 x1} = E_{1024,1}",
       SQG_SpNnz(Ltop) = 1 and Ltop.cols[1][1] = [ 1024 ] and IsOne(Ltop.cols[1][2][1]));

# --- [cell 79, code] ---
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

Verify("L_{e_i} e_1 = e_i for the 1024 PBW elements (the regular representation is faithful)",
       ForAll([1..1024], function(i)
           local v;
           v := SQG_SpApplyPBW(pbwExps[i], Lroot, A.one);
           return v[1] = [ i ] and IsOne(v[2][1]);
       end));

#############################################################################
##  [cell 80, markdown]
##
## ## 13. Plugging in values of the parameters
##
## When a numerical value is needed there are two equivalent ways; the cell below does both and checks that they agree.
##
## 1. **Specialize the generic matrices.** `SQG_SpSpecialize(M, indets, vals)` substitutes `vals` for the indeterminates `indets` in every entry. It is fast.
## 2. **Recompute from scratch at the values.** `RunPipeline(qv, exps, degs)` runs relations → Gröbner basis → PBW normal forms → blocks → matrices over $\mathbb Q$ with the numerical braiding matrix `qv`.
##    It is slower but needs no theory about specialization: it is an independent check.
#############################################################################

# --- [cell 81, code] ---
# The whole computation (relations, Groebner basis, PBW matrices of the generators) for a numerical braiding matrix qv.
RunPipeline := function(qv, exps, degs)
    local nn, rl, G, Aq, rt, nfq, PBq;
    nn  := Length(qv);
    rl  := SQG_RelsOf(qv);
    # Quotient data, built inline (same three GBNP calls as in section 9).
    G   := SGrobner(rl);
    Aq  := rec( GB := G, B := List(BaseQA(G, nn, 0), p -> p[1][1]), dim := DimQA(G, nn), one := One(qv[1][1]) );
    rt  := SQG_RootVectors(qv);
    nfq := PBWNormalForms(Aq, rt, exps);
    PBq := SQG_BlockInverses(SQG_BlockBasis(Aq, nfq, degs));
    return rec( A := Aq, PB := PBq, L := List([1..nn], i -> LeftMat(Aq, PBq, SQG_Gen(i))) );
end;;

# --- [cell 82, code] ---
# Cross-check: specialization of the generic matrices = computation from scratch, for several values of (q12, q23, q34).
indetsQ := [ q12, q23, q34 ];;
for vals in [ [2,3,5], [-1,2,1/3], [7/5,-3,2] ] do
    qv := SQG_BraidingFromDiagram(vertexLabels, edgeLabels, [ [0, vals[1], 1, 1], [0, 0, vals[2], 1], [0, 0, 0, vals[3]], [0, 0, 0, 0] ]);
    R  := RunPipeline(qv, pbwExps, degs);
    specL := List(L, M -> SQG_SpSpecialize(M, indetsQ, vals));
    ok := R.A.dim = 1024 and specL = R.L;
    Print("  (q12,q23,q34) = ", vals, ":  dim = ", R.A.dim, ",  specialization = recomputation: ", ok, "\n");
    if not ok then
        Error("cross-check failed for the values ", vals);
    fi;
od;

#############################################################################
##  [cell 83, markdown]
##
## ## 14. The Verma module: $y_i$, $K_i$
##
## The Verma module of weight $\beta$ is $\mathsf V(\beta)=\mathcal B(V)\otimes\Bbbk_\beta$, with basis $e_j\otimes v$ ($e_j$ the PBW basis, $v=1\otimes1$ the top vector).
##
## * $x_i$ acts by left multiplication: the matrices $L_{x_i}$ of §12 (they do not depend on $\beta$).
## * $K_i$ acts on $e\otimes v$ of $\mathbb Z^4$-degree $d$ by the scalar $\kappa_i\prod_j(q_{ij}q_{ji})^{d_j}$, where $\kappa_i$ is the scalar by which $K_i$ acts on $v$.
##   With $q_{12}q_{21}=q_{23}q_{32}=q_{34}q_{43}=-1$ and the other products equal to $1$: $K_1=\kappa_1\mathrm{diag}\big((-1)^{d_2}\big)$, $K_2=\kappa_2\mathrm{diag}\big((-1)^{d_1+d_3}\big)$, $K_3=\kappa_3\mathrm{diag}\big((-1)^{d_2+d_4}\big)$, $K_4=\kappa_4\mathrm{diag}\big((-1)^{d_3}\big)$.
## * $y_i$ is determined by $y_iv=0$ and the cross relations $\;y_ix_j=q_{ji}\,x_jy_i+\delta_{i,j}(1-K_i)\;$, $\;K_ix_j=q_{ij}q_{ji}\,x_jK_i$. Unwinding them on a word $a_1\cdots a_m$:
## $$y_i(a_1\cdots a_m\,v)=\sum_{k:\ a_k=i}\Big(\prod_{l<k}q_{a_l,i}\Big)\Big(1-\kappa_i\prod_{l>k}q_{i,a_l}q_{a_l,i}\Big)\;a_1\cdots\widehat{a_k}\cdots a_m\,v .$$
##
## $\kappa_1,\dots,\kappa_4$ are four **more indeterminates**: the field of coefficients is now $\mathbb Q(q_{12},q_{23},q_{34},\kappa_1,\dots,\kappa_4)$, so one computation covers every weight.
## `SQG_YAction(i, p, qm, kappa)` applies the formula to a polynomial, and `YMat(A, PB, i, qm, kappa)` gives the sparse matrix of $y_i$ in the PBW basis (it is `ActionMat` with that map; it is well defined on the quotient, which is checked below).
#############################################################################

# --- [cell 84, code] ---
# kappa_i = scalar by which K_i acts on the top vector v: four more indeterminates.
k1 := Indeterminate(Rationals, "kappa1");;
k2 := Indeterminate(Rationals, "kappa2");;
k3 := Indeterminate(Rationals, "kappa3");;
k4 := Indeterminate(Rationals, "kappa4");;
kappa := [ k1, k2, k3, k4 ];;

# --- [cell 85, code] ---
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

# Sparse matrix of y_i on V(beta) in the PBW basis of B(V).
YMat := function(A, PB, i, qm, kappa)
    return ActionMat(A, PB, p -> SQG_YAction(i, p, qm, kappa));
end;;

# K_i: diagonal matrices, kappa_i * prod_j (q_ij q_ji)^(d_j) on the basis vector of degree d.
SQG_KMatrices := function(qm, kappa, degs)
    return List([1..Length(qm)], i -> SQG_SpDiagonal(List(degs, d ->
               kappa[i] * Product([1..Length(qm)], j -> (qm[i][j] * qm[j][i])^d[j]))));
end;;

# --- [cell 86, code] ---
Y    := List([1..n], i -> YMat(A, PB, i, qm, kappa));;
Kmat := SQG_KMatrices(qm, kappa, degs);;

Print("  nonzero entries of Y_1, ..., Y_4: ", List(Y, SQG_SpNnz), "\n");
Verify("K_1 = kappa1 diag((-1)^d2),  K_2 = kappa2 diag((-1)^(d1+d3)),  K_3 = kappa3 diag((-1)^(d2+d4)),  K_4 = kappa4 diag((-1)^d3)",
       SQG_SpIsZero(SQG_SpAdd(Kmat[1], SQG_SpDiagonal(List(degs, d -> k1 * (-1)^d[2])), -1))
       and SQG_SpIsZero(SQG_SpAdd(Kmat[2], SQG_SpDiagonal(List(degs, d -> k2 * (-1)^(d[1] + d[3]))), -1))
       and SQG_SpIsZero(SQG_SpAdd(Kmat[3], SQG_SpDiagonal(List(degs, d -> k3 * (-1)^(d[2] + d[4]))), -1))
       and SQG_SpIsZero(SQG_SpAdd(Kmat[4], SQG_SpDiagonal(List(degs, d -> k4 * (-1)^d[3])), -1)));

#############################################################################
##  [cell 87, markdown]
##
## ### Checks: the module structure
##
## * $y_iv=0$: the first column of each $Y_i$ is zero;
## * $y_i$ is **well defined** on $\mathcal B(V)$: it sends every element of the Gröbner basis (the relations) to $0$ modulo the ideal;
## * the cross relations hold **as matrices**: $Y_iL_{x_j}-q_{ji}L_{x_j}Y_i=\delta_{i,j}(1-K_i)$ and $K_iL_{x_j}=q_{ij}q_{ji}L_{x_j}K_i$. (Together with $y_iv=0$ they determine the action on all of $\mathsf V(\beta)$.)
## * $Y_i$ lowers the $\mathbb Z^4$-degree by $\varepsilon_i$, and $Y_i^2=0$.
#############################################################################

# --- [cell 88, code] ---
Verify("y_i v = 0 (the first column of Y_i is zero)", ForAll(Y, M -> Length(M.cols[1][1]) = 0));
Verify("y_i is well defined: it maps the relations (Groebner basis) to 0",
       ForAll(A.GB, g -> ForAll([1..n], i -> IsZero(NormalCoords(A, SQG_YAction(i, g, qm, kappa))))));

# --- [cell 89, code] ---
# Kronecker delta, and the identity matrix (with the coefficients in the field of rational functions).
Kd  := function(i, j)
           if i = j then
               return 1;
           fi;
           return 0;
       end;;
IdN := SQG_SpIdentity(1024, One(q12));;

for i in [1..n] do
    for j in [1..n] do
        Verify(Concatenation("y", String(i), " x", String(j), " - q", String(j), String(i),
                             " x", String(j), " y", String(i), " = delta (1 - K", String(i), ")"),
               SQG_SpIsZero(SQG_SpAdd(SQG_SpAdd(SQG_SpMul(Y[i], L[j]), SQG_SpMul(L[j], Y[i]), -qm[j][i]),
                                      SQG_SpAdd(IdN, Kmat[i], -1), -Kd(i, j))));
    od;
od;

# --- [cell 90, code] ---
Verify("K_i x_j = q_ij q_ji x_j K_i  for all i, j",
       ForAll(Cartesian([1..n], [1..n]), ij -> SQG_SpIsZero(SQG_SpAdd(SQG_SpMul(Kmat[ij[1]], L[ij[2]]),
                                                SQG_SpMul(L[ij[2]], Kmat[ij[1]]), -qm[ij[1]][ij[2]] * qm[ij[2]][ij[1]]))));
for i in [1..n] do
    Verify(Concatenation("Y", String(i), " has degree -e", String(i), " and Y", String(i), "^2 = 0"),
           SQG_SpGradedOK(Y[i], -IdentityMat(n)[i], degs) and SQG_SpIsZero(SQG_SpMul(Y[i], Y[i])));
od;

#############################################################################
##  [cell 91, markdown]
##
## ## 15. The top vector: $y_{\mathrm{top}}x_{\mathrm{top}}$ and the scalar $c(\beta)$
##
## With $x_{\mathrm{top}}=x_4x_{34}x_3x_{234}x_{23}x_2x_{1234}x_{123}x_{12}x_1$ (the element of degree $20$, §12) and $y_{\mathrm{top}}=y_4y_{34}y_3y_{234}y_{23}y_2y_{1234}y_{123}y_{12}y_1$, the root vectors $y_\beta$ built from $y_1,\dots,y_4$ with the **same** braided commutators,
## $$y_{\mathrm{top}}\,x_{\mathrm{top}}\,v=c(\beta)\,v,\qquad c(\beta)\in\mathbb Q(q_{12},q_{23},q_{34},\kappa_1,\dots,\kappa_4).$$
## In matrix terms $Y_{\mathrm{top}}X_{\mathrm{top}}=c\,E_{1,1}$, because $X_{\mathrm{top}}=E_{1024,1}$ and $Y_{\mathrm{top}}$ sends $e_{1024}$ to $c\,e_1$ and everything else to $0$.
## Since $\mathcal B(V)$ is a Frobenius algebra, the Verma module is simple **iff $c(\beta)\ne0$** (as in ranks 2 and 3; §16 confirms it on 256 weights).
#############################################################################

# --- [cell 92, code] ---
# The y-root vectors: the same braided commutators as for the x's (SQG_RootVectorsBy with sparse matrices).
Yroot := SQG_RootVectorsBy(SQG_SpOps, qm, Y);;
rootNamesY := [ "Y1", "Y12", "Y123", "Y1234", "Y2", "Y23", "Y234", "Y3", "Y34", "Y4" ];;
for k in [1..10] do
    Verify(Concatenation(rootNamesY[k], "^2 = 0"), SQG_SpIsZero(SQG_SpMul(Yroot[k], Yroot[k])));
od;

# --- [cell 93, code] ---
Ytop := SQG_DecreasingProduct(SQG_SpOps, Yroot);;
Verify("the only nonzero entry of Y_top is (1,1024)",
       SQG_SpNnz(Ytop) = 1 and Ytop.cols[1024][1] = [ 1 ]);

Xtop := Ltop;;                          # = E_{1024,1}
cc   := SQG_Cancel(Ytop.cols[1024][2][1]);;       # the scalar c(beta):  Y_top X_top = c E_{1,1}
YX   := SQG_SpMul(Ytop, Xtop);;
Verify("Y_top X_top = c * E_{1,1}", SQG_SpNnz(YX) = 1 and YX.cols[1][1] = [ 1 ] and IsZero(YX.cols[1][2][1] - cc));

#############################################################################
##  [cell 94, markdown]
##
## ### The closed form of $c(\beta)$
##
## The result (for $q_{13}=q_{24}=q_{14}=1$, as fixed in §7) is
## $$c(\beta)=-1024\,q_{12}^{-12}\,q_{23}^{-12}\,q_{34}^{-6}\;(1-\kappa_1)(1+\kappa_1\kappa_2)(1-\kappa_1\kappa_2\kappa_3)(1+\kappa_1\kappa_2\kappa_3\kappa_4)(1-\kappa_2)(1+\kappa_2\kappa_3)(1-\kappa_2\kappa_3\kappa_4)(1-\kappa_3)(1+\kappa_3\kappa_4)(1-\kappa_4).$$
## There is **one factor for each positive root** $\beta=\sum_ib_i\alpha_i$: the factor is $1-\kappa^{\beta}\prod_{i<j}(q_{ij}q_{ji})^{b_ib_j}$ with $\kappa^\beta=\prod_i\kappa_i^{b_i}$, as in ranks 2 and 3;
## `SQG_RootFactor(qm, kappa, b)` computes it. (That this is the general pattern is an *observation* from the examples computed in the three notebooks, not a theorem proved here.)
## The constants $-2,\ -16,\ -1024$ of ranks $2,3,4$ are $-2^1,\ -2^4,\ -2^{10}$ (the tetrahedral numbers). The monomial $q_{12}^{-12}q_{23}^{-12}q_{34}^{-6}$ is a unit of the Laurent ring, so $c(\beta)\neq0$ exactly when no factor vanishes (in characteristic $\ne2$).
## GAP cannot factor the expanded numerator (ten variables), so the closed form is checked as an identity of rational functions.
#############################################################################

# --- [cell 95, code] ---
# The factor of c(beta) attached to the positive root of multidegree b:  1 - kappa^b * prod_{i<j} (q_ij q_ji)^(b_i b_j).
SQG_RootFactor := function(qm, kappa, b)
    local s, i, j;
    s := Product([1..Length(b)], i -> kappa[i]^b[i]);
    for i in [1..Length(b)] do
        for j in [i+1..Length(b)] do
            s := s * (qm[i][j] * qm[j][i])^(b[i] * b[j]);
        od;
    od;
    return 1 - s;
end;;

# --- [cell 96, code] ---
Print("Denominator of c: ", DenominatorOfRationalFunction(cc), "\n");
Print("Number of terms of the numerator of c (expanded): ", Length(ExtRepPolynomialRatFun(NumeratorOfRationalFunction(cc))) / 2, "\n");

cformula := -1024 * q12^-12 * q23^-12 * q34^-6 * (1-k1) * (1+k1*k2) * (1-k1*k2*k3) * (1+k1*k2*k3*k4)
                  * (1-k2) * (1+k2*k3) * (1-k2*k3*k4) * (1-k3) * (1+k3*k4) * (1-k4);;
Verify("c = -1024 q12^-12 q23^-12 q34^-6 (1-k1)(1+k1k2)(1-k1k2k3)(1+k1k2k3k4)(1-k2)(1+k2k3)(1-k2k3k4)(1-k3)(1+k3k4)(1-k4)",
       IsZero(cc - cformula));
Verify("c = -1024 q12^-12 q23^-12 q34^-6 * product over the ten roots of SQG_RootFactor",
       IsZero(cc + 1024 * q12^-12 * q23^-12 * q34^-6 * Product(List(rdeg, b -> SQG_RootFactor(qm, kappa, b)))));

#############################################################################
##  [cell 97, markdown]
##
## ### The same computation with $q_{13},q_{24},q_{14}\neq1$ (numerical check)
##
## In §7 the three entries between vertices that are not joined were fixed to $1$. Making them indeterminates is **not** only a change in §7 (the lists of indeterminates in §13 and §16, and the closed forms in §15 and §17, mention the three parameters explicitly),
## and it makes §10 much slower (the PBW normal forms took 448 s instead of 8 s on the machine where the notebook was developed). What *is* checked here, cheaply, is that nothing changes in structure when the three entries are not $1$:
## `CheckAtValues(qv)` runs the pipeline of §8–§15 for **numerical** values of all six entries (relations, Gröbner basis, PBW basis, derivations, regular representation, $y_i$ with symbolic $\kappa_i$, and $c$), with the same functions as above.
## At a generic point $(q_{12},q_{23},q_{34},q_{13},q_{24},q_{14})=(3,2,7,5,11,13)$ it must give again dimension $1024$, the same Hilbert series, the fifteen relations killed by the derivations, stacked derivations of rank $1023$, and
## $$c(\beta)=-1024\,q_{12}^{-12}q_{23}^{-12}q_{34}^{-6}\,q_{13}^{-18}q_{24}^{-14}q_{14}^{-14}\prod_{\beta\in\Phi^+}\big(1-\kappa^\beta\textstyle\prod_{i<j}(q_{ij}q_{ji})^{b_ib_j}\big).$$
## The exponents of $q_{13},q_{24},q_{14}$ in the monomial were found by comparing $c$ at numerical points where only one of them is different from $1$; the identity is **checked at one generic point, not proved** for symbolic $q_{13},q_{24},q_{14}$.
#############################################################################

# --- [cell 98, code] ---
# The computation of sections 8-15 at numerical values of ALL the entries of the braiding (qv = a matrix of numbers).
CheckAtValues := function(qv)
    local nn, rl, G, Aq, rt, nfq, PBq, Dq, Lq, Lrq, Yq, Yrq, Ytq, cq, cfq;
    nn  := Length(qv);
    rl  := SQG_RelsOf(qv);
    G   := SGrobner(rl);
    Aq  := rec( GB := G, B := List(BaseQA(G, nn, 0), p -> p[1][1]), dim := DimQA(G, nn), one := One(qv[1][1]) );
    rt  := SQG_RootVectors(qv);
    nfq := PBWNormalForms(Aq, rt, pbwExps);
    PBq := SQG_BlockInverses(SQG_BlockBasis(Aq, nfq, degs));
    Dq  := List([1..nn], i -> DerMat(Aq, PBq, i, qv));
    Lq  := List([1..nn], i -> LeftMat(Aq, PBq, SQG_Gen(i)));
    Lrq := SQG_RootVectorsBy(SQG_SpOps, qv, Lq);
    Yq  := List([1..nn], i -> YMat(Aq, PBq, i, qv, kappa));
    Yrq := SQG_RootVectorsBy(SQG_SpOps, qv, Yq);
    Ytq := SQG_DecreasingProduct(SQG_SpOps, Yrq);
    cq  := SQG_Cancel(Ytq.cols[1024][2][1]);
    cfq := -1024 * qv[1][2]^-12 * qv[2][3]^-12 * qv[3][4]^-6 * qv[1][3]^-18 * qv[2][4]^-14 * qv[1][4]^-14
           * Product(List(rdeg, b -> SQG_RootFactor(qv, kappa, b)));
    return rec( dim := Aq.dim,
                hilbert := List([0..Maximum(List(Aq.B, Length))], d -> Number(Aq.B, m -> Length(m) = d)),
                killed := ForAll(rl, r -> ForAll([1..nn], i -> IsZero(NormalCoords(Aq, SQG_SkewDer(i, r, qv))))),
                rankD := Sum(SQG_StackedRanks(Dq, PBq, 0 * Aq.one)),
                relationsHold := ForAll(SQG_RelsBy(SQG_SpOps, qv, Lrq), SQG_SpIsZero),
                topIsSingle := SQG_SpNnz(Ytq) = 1 and Ytq.cols[1024][1] = [ 1 ],
                closedForm := IsZero(cq - cfq) );
end;;

# --- [cell 99, code] ---
# A generic point: (q12, q23, q34, q13, q24, q14) = (3, 2, 7, 5, 11, 13).
qvGeneric := SQG_BraidingFromDiagram(vertexLabels, edgeLabels, [ [0, 3, 5, 13], [0, 0, 2, 11], [0, 0, 0, 7], [0, 0, 0, 0] ]);;
gen := CheckAtValues(qvGeneric);;

Verify("q13, q24, q14 <> 1 (point (3,2,7,5,11,13)): dimension 1024 and the same Hilbert series", gen.dim = 1024 and gen.hilbert = hilb);
Verify("q13, q24, q14 <> 1: the fifteen relations are killed by the four derivations", gen.killed);
Verify("q13, q24, q14 <> 1: the stacked derivations have rank 1023 (the relations define B(V))", gen.rankD = 1023);
Verify("q13, q24, q14 <> 1: the fifteen relations hold for the matrices of left multiplication", gen.relationsHold);
Verify("q13, q24, q14 <> 1: Y_top has one entry and c = -1024 q12^-12 q23^-12 q34^-6 q13^-18 q24^-14 q14^-14 * product of the ten root factors",
       gen.topIsSingle and gen.closedForm);

#############################################################################
##  [cell 100, markdown]
##
## ## 16. The simple quotient $\mathsf L(\beta)$ and the weights where $c(\beta)$ vanishes
##
## When $c(\beta)=0$ the Verma module is not simple. The simple quotient $\mathsf L(\beta)$ is computed multidegree by multidegree from the matrices $Y_i$ at numerical values:
## let $T_0=(1)$ and, for the multidegree $d$, let $T_d$ be a basis of the row space of the stacked matrices $T_{d-\varepsilon_i}\cdot Y_i[\text{degree }d-\varepsilon_i,\ \text{degree }d]$.
## Then $\dim\mathsf L(\beta)_d=\mathrm{rank}\,T_d$ (these rows are the functionals $w\mapsto(Y_{u_1}\cdots Y_{u_k}w)_{\text{component on }v}$, i.e. the Shapovalov form in degree $d$).
## The blocks $Y_i[\cdot,\cdot]$ are small (at most $24\times24$): the multidegree blocks of §10 are used, so that no $1024\times1024$ matrix is ever expanded.
##
## `SQG_SimpleQuotient(Yn, PB)` returns the multidegrees (sorted by total degree), the dimensions of $\mathsf L(\beta)_d$ and of $\mathsf V(\beta)_d$;
## `SQG_HilbertByHeight` adds the dimensions by total degree, and `SQG_FirstDrop` gives the first multidegree where $\dim\mathsf L(\beta)_d<\dim\mathsf V(\beta)_d$ (the degree of the first singular vector).
#############################################################################

# --- [cell 101, code] ---
# Dimensions of the simple quotient by multidegree: Yn = numerical sparse matrices Y_i, PB = the block record of section 10.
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
                Rb := BaseMat(R);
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

# Hilbert series of the simple quotient, by total degree.
SQG_HilbertByHeight := function(S)
    local h, k;
    h := ListWithIdenticalEntries(Maximum(List(S.degrees, Sum)) + 1, 0);
    for k in [1..Length(S.degrees)] do
        h[Sum(S.degrees[k]) + 1] := h[Sum(S.degrees[k]) + 1] + S.dims[k];
    od;
    return h;
end;;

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
##  [cell 102, markdown]
##
## **Numerical values.** The braiding is specialized once, at $(q_{12},q_{23},q_{34})=(2,3,5)$. Each $Y_i$ is **affine in $\kappa_i$** and does not involve the other $\kappa_j$ (the formula of §14 has the factor $1-\kappa_i\cdot(\text{monomial in }q)$),
## so $Y_i=Y_i^{(0)}+\kappa_i\,Y_i^{(1)}$ with two *constant* sparse matrices; these are obtained from the specializations $\kappa_i=0$ and $\kappa_i=1$.
## Then the matrices at *any* weight $\kappa$ are a cheap sparse combination, and no rational-function arithmetic is needed per weight. The cell checks the splitting against a direct specialization of all the entries at one weight.
#############################################################################

# --- [cell 103, code] ---
# Numerical values (q12, q23, q34) = (2, 3, 5); Y_i = Y0_i + kappa_i * Y1_i.
qvals  := [ 2, 3, 5 ];;
Y0 := List([1..n], i -> SQG_SpSpecialize(Y[i], [ q12, q23, q34, kappa[i] ], Concatenation(qvals, [ 0 ])));;
Y1 := List([1..n], i -> SQG_SpAdd(SQG_SpSpecialize(Y[i], [ q12, q23, q34, kappa[i] ], Concatenation(qvals, [ 1 ])), Y0[i], -1));;
Ysp := kv -> List([1..n], i -> SQG_SpAdd(Y0[i], Y1[i], kv[i]));;

# The scalar c at a weight, from the matrix computed in section 15, and the braiding matrix at the numerical values.
indets := [ q12, q23, q34, k1, k2, k3, k4 ];;
cAt    := kv -> SQG_SpecializeEntry(cc, indets, Concatenation(qvals, kv));;
qmNum  := SQG_BraidingFromDiagram(vertexLabels, edgeLabels, [ [0, 2, 1, 1], [0, 0, 3, 1], [0, 0, 0, 5], [0, 0, 0, 0] ]);;

Verify("Y_i(kappa) = Y0_i + kappa_i Y1_i agrees with the direct specialization of the entries (weight (2,-1/2,3,1/5))",
       ForAll([1..n], i -> SQG_SpIsZero(SQG_SpAdd(Ysp([2,-1/2,3,1/5])[i],
                                SQG_SpSpecialize(Y[i], indets, Concatenation(qvals, [2,-1/2,3,1/5])), -1))));

#############################################################################
##  [cell 104, markdown]
##
## **A generic weight.** For $\kappa=(2,3,5,7)$ no factor of $c$ vanishes, so $\mathsf L(\beta)=\mathsf V(\beta)$ has the Hilbert series of $\mathcal B(V)$.
#############################################################################

# --- [cell 105, code] ---
S  := SQG_SimpleQuotient(Ysp([2,3,5,7]), PB);;
hL := SQG_HilbertByHeight(S);;
Print("  kappa = [2,3,5,7]:  c = ", cAt([2,3,5,7]), "\n  Hilbert series of L = ", hL, ",  dim = ", Sum(hL), "\n");
Verify("generic weight: L(beta) = V(beta), dimension 1024", hL = hilb and Sum(S.dims) = 1024);

# --- [cell 106, code] ---
# The pattern of vanishing factors of c: a 0/1 vector with one entry per positive root (numerical kappa, braiding qmNum).
SQG_Indicator := function(condition)
    if condition then
        return 1;
    fi;
    return 0;
end;;
bits := kv -> List(rdeg, b -> SQG_Indicator(IsZero(SQG_RootFactor(qmNum, kv, b))));;

#############################################################################
##  [cell 107, markdown]
##
## **One vanishing factor.** One weight for each positive root, chosen so that exactly the factor of that root vanishes (in the order of §3). In each case $c(\beta)=0$ and the simple quotient is smaller than the Verma module;
## the cell prints the dimension and the **first multidegree where $\mathsf L(\beta)$ is smaller than $\mathsf V(\beta)$**. It is expected to be exactly the root: the singular vector sits in the degree of the root whose factor vanishes.
#############################################################################

# --- [cell 108, code] ---
# One weight per root (convex order); only the factor of that root vanishes.
kappaOfRoot := [ [1, 2, 2, 2],            # alpha1:                       1 - k1 = 0
                 [2, -1/2, 3, 2],         # alpha1+alpha2:                1 + k1 k2 = 0
                 [2, 3, 1/6, 3],          # alpha1+alpha2+alpha3:         1 - k1 k2 k3 = 0
                 [2, 2, 1/2, -1/2],       # alpha1+...+alpha4:            1 + k1 k2 k3 k4 = 0
                 [2, 1, 2, 2],            # alpha2:                       1 - k2 = 0
                 [2, 2, -1/2, 3],         # alpha2+alpha3:                1 + k2 k3 = 0
                 [2, 2, 3, 1/6],          # alpha2+alpha3+alpha4:         1 - k2 k3 k4 = 0
                 [2, 2, 1, 2],            # alpha3:                       1 - k3 = 0
                 [2, 2, 2, -1/2],         # alpha3+alpha4:                1 + k3 k4 = 0
                 [2, 2, 2, 1] ];;         # alpha4:                       1 - k4 = 0
for k in [1..10] do
    kv := kappaOfRoot[k];
    S  := SQG_SimpleQuotient(Ysp(kv), PB);
    hL := SQG_HilbertByHeight(S);
    Print("  root ", rdeg[k], ", kappa = ", kv, ":  dim L = ", Sum(hL), ",  first drop at ", SQG_FirstDrop(S), "\n");
    Verify(Concatenation("root ", String(rdeg[k]), ": only its factor vanishes, c = 0, dim L = 512, first drop at ", String(rdeg[k])),
           bits(kv) = IdentityMat(10)[k] and IsZero(cAt(kv)) and Sum(hL) = 512 and SQG_FirstDrop(S) = rdeg[k]);
od;

#############################################################################
##  [cell 109, markdown]
##
## **A grid of weights.** All $\kappa\in\{1,-1,2,-\tfrac12\}^4$ (256 weights, $q=(2,3,5)$). For each weight the cell computes $c(\beta)$ (from the matrix of §15), the dimension of $\mathsf L(\beta)$ and the *pattern* of vanishing factors
## (a $0/1$ vector, one entry per root in the order of §3). It checks that $\dim\mathsf L(\beta)=1024$ **iff** $c(\beta)\ne0$, that $c(\beta)=0$ iff some factor vanishes, and whether the dimension depends only on the pattern
## (on this grid); then the table of patterns that occur is printed.
#############################################################################

# --- [cell 110, code] ---
grid  := [ 1, -1, 2, -1/2 ];;
table := [];;
agree := true;;
for kv in Tuples(grid, n) do
    S  := SQG_SimpleQuotient(Ysp(kv), PB);
    dL := Sum(S.dims);
    bt := bits(kv);
    cz := IsZero(cAt(kv));
    if (dL = 1024) <> (not cz) or (Sum(bt) = 0) <> (not cz) then
        agree := false;
    fi;
    Add(table, [ bt, dL, kv ]);
od;
Print("  weights computed: ", Length(table), "\n");
Verify("on the 256 weights:  dim L = 1024  <=>  c <> 0  <=>  no factor vanishes", agree);
Verify("on the grid, dim L depends only on the pattern of vanishing factors",
       Length(Set(List(table, r -> [ r[1], r[2] ]))) = Length(Set(List(table, r -> r[1]))));

# --- [cell 111, code] ---
# One line per pattern: vanishing factors (roots in the order a1, a12, a123, a1234, a2, a23, a234, a3, a34, a4), dim L, one example.
firstOf  := pt -> First(table, t -> t[1] = pt);;
patterns := Set(List(table, r -> r[1]));;
SortBy(patterns, pt -> [ Sum(pt), -firstOf(pt)[2], pt ]);
Print("  number of different patterns: ", Length(patterns), "\n");
Print("  pattern       dim L   example kappa\n");
for pt in patterns do
    row := firstOf(pt);
    Print("  ", JoinStringsWithSeparator(List(pt, String), ""), "    ", String(row[2], 5), "   ", row[3], "\n");
od;

#############################################################################
##  [cell 112, markdown]
##
## Reading the table (the weights are a sample of the weight space, not a classification):
##
## * The first row is the generic situation, $c(\beta)\neq0$: $\mathsf L(\beta)=\mathsf V(\beta)$ and the dimension is $1024$.
## * The rows with a single $1$ are the ten roots: **one vanishing factor gives $\dim\mathsf L(\beta)=512$**, half of the Verma module, and (see above) the singular vector sits in the multidegree of that root.
## * When several factors vanish at the same time the simple module is smaller. The dimensions that occur on this grid are $1024,\ 512,\ 384,\ 320,\ 280,\ 256,\ 224,\ 192,\ 160,\ 128,\ 96,\ 75,\ 64,\ 40,\ 24,\ 16,\ 10,\ 5$ and $1$:
##   the last one is the **trivial module** (all the $x_i$ act by $0$) at $\kappa=(1,1,1,1)$, where every $x_iv$ is singular because $y_ix_iv=(1-\kappa_i)v=0$.
##   The dimension is not always a power of $2$ (for instance $75=3\cdot5^2$ at $\kappa=(1,-1,-1,1)$).
## * The Hilbert series of $\mathsf L(\beta)$ for each weight can be obtained with `SQG_HilbertByHeight(SQG_SimpleQuotient(Ysp(kv), PB))`.
#############################################################################

#############################################################################
##  [cell 113, markdown]
##
## ## 17. Cross-check: rank 3 with the same functions
##
## Nothing above is specific to rank 4 except the data of §8 (root multidegrees, heights, the two functions `SQG_RootVectorsBy`/`SQG_RelsBy`) and the diagram of §7.
## As a test of the generality of the code, the **rank-3 algebra of dimension 64** (type $A_3$, vertices $1,2,3$ of the same diagram, so $q_{13}=1$) is recomputed here with the very same functions
## (`SQG_AdCBy`, `SQG_PBWExponents`, `SQG_PBWElement`, `PBWNormalForms`, `SQG_BlockBasis`, `ActionMat`, `DerMat`, `YMat`, `SQG_StackedRanks`, `SQG_RootFactor`, ...), only with the data of $A_3$:
## roots $\alpha_1<\alpha_1+\alpha_2<\alpha_1+\alpha_2+\alpha_3<\alpha_2<\alpha_2+\alpha_3<\alpha_3$ and the eight relations
## $x_1^2,\ x_2^2,\ x_3^2,\ x_1x_3-q_{13}x_3x_1,\ x_{12}^2,\ x_{23}^2,\ x_{123}^2,\ [x_{12},x_{23}]_c+2q_{12}x_2x_{123}$.
## The results must agree with the rank-3 notebook at $q_{13}=1$: $\dim=64$, Hilbert series $[1,3,5,8,10,10,10,8,5,3,1]$, and
## $c(\beta)=-16\,q_{12}^{-6}q_{23}^{-4}(1-\kappa_1)(1-\kappa_2)(1-\kappa_3)(1+\kappa_1\kappa_2)(1+\kappa_2\kappa_3)(1-\kappa_1\kappa_2\kappa_3)$.
#############################################################################

# --- [cell 114, code] ---
# Type A3 at q = -1 (vertices 1, 2, 3): data of the algebra.
rdeg3    := [ [1,0,0], [1,1,0], [1,1,1], [0,1,0], [0,1,1], [0,0,1] ];;
heights3 := ListWithIdenticalEntries(6, 2);;

# Root vectors x1, x12, x123, x2, x23, x3 (convex order) from the generators g = [g1, g2, g3].
SQG_RootVectors3By := function(ops, qm, g)
    local g12, g23, g123;
    g12  := SQG_AdCBy(ops, qm, g[1], [1,0,0], g[2], [0,1,0]);
    g23  := SQG_AdCBy(ops, qm, g[2], [0,1,0], g[3], [0,0,1]);
    g123 := SQG_AdCBy(ops, qm, g[1], [1,0,0], g23,  [0,1,1]);
    return [ g[1], g12, g123, g[2], g23, g[3] ];
end;;

# The eight defining relations from r = [ x1, x12, x123, x2, x23, x3 ].
SQG_Rels3By := function(ops, qm, r)
    local sq;
    sq := a -> ops.mul(a, a);
    return [ sq(r[1]), sq(r[4]), sq(r[6]),
             SQG_AdCBy(ops, qm, r[1], [1,0,0], r[6], [0,0,1]),                 # x1 x3 - q13 x3 x1
             sq(r[2]), sq(r[5]), sq(r[3]),
             ops.add(SQG_AdCBy(ops, qm, r[2], [1,1,0], r[5], [0,1,1]),         # [x12, x23]_c + 2 q12 x2 x123
                     ops.mul(r[4], r[3]), 2 * qm[1][2]) ];
end;;

# --- [cell 115, code] ---
qm3    := qm{[1..3]}{[1..3]};;
roots3 := SQG_RootVectors3By(SQG_PolyOps, qm3, List([1..3], SQG_Gen));;
rels3  := SQG_Rels3By(SQG_PolyOps, qm3, roots3);;

GB3 := SGrobner(rels3);;
A3  := rec( GB := GB3, B := List(BaseQA(GB3, 3, 0), p -> p[1][1]), dim := DimQA(GB3, 3), one := One(q12) );;

exps3 := SQG_PBWExponents(heights3, rdeg3);;
degs3 := List(exps3, e -> SQG_PBWDegree(e, rdeg3));;
nfs3  := PBWNormalForms(A3, roots3, exps3);;
PB3   := SQG_BlockBasis(A3, nfs3, degs3);;
hilb3 := List([0..Maximum(List(A3.B, Length))], d -> Number(A3.B, m -> Length(m) = d));;

Verify("rank 3: dim = 64 and the Hilbert series is [1,3,5,8,10,10,10,8,5,3,1] = prod (1 + t^|beta|)",
       A3.dim = 64 and hilb3 = [1,3,5,8,10,10,10,8,5,3,1] and hilb3 = SQG_PBWHilbert(List(rdeg3, Sum), heights3));
Verify("rank 3: det P is a unit of the Laurent ring", SQG_IsLaurentUnit(Product(PB3.P, DeterminantMat)));

# --- [cell 116, code] ---
PB3 := SQG_BlockInverses(PB3);;
D3  := List([1..3], i -> DerMat(A3, PB3, i, qm3));;
Verify("rank 3: the stacked derivations have rank dim - 1 = 63 (the eight relations define B(V))",
       Sum(SQG_StackedRanks(D3, PB3, 0 * A3.one)) = 63);

# Verma module and the scalar c in rank 3 (the same kappa1, kappa2, kappa3 as above).
Y3     := List([1..3], i -> YMat(A3, PB3, i, qm3, kappa));;
Yroot3 := SQG_RootVectors3By(SQG_SpOps, qm3, Y3);;
Ytop3  := SQG_DecreasingProduct(SQG_SpOps, Yroot3);;
c3     := SQG_Cancel(Ytop3.cols[64][2][1]);;

Verify("rank 3: the Y-root vectors square to zero", ForAll(Yroot3, M -> SQG_SpIsZero(SQG_SpMul(M, M))));
Verify("rank 3: c = -16 q12^-6 q23^-4 (1-k1)(1-k2)(1-k3)(1+k1k2)(1+k2k3)(1-k1k2k3)  (the rank-3 notebook at q13 = 1)",
       IsZero(c3 + 16 * q12^-6 * q23^-4 * (1-k1) * (1-k2) * (1-k3) * (1+k1*k2) * (1+k2*k3) * (1-k1*k2*k3)));
Verify("rank 3: c = -16 q12^-6 q23^-4 * product over the six roots of SQG_RootFactor",
       IsZero(c3 + 16 * q12^-6 * q23^-4 * Product(List(rdeg3, b -> SQG_RootFactor(qm3, kappa{[1..3]}, b)))));

#############################################################################
##  [cell 117, markdown]
##
## ## 18. Adapting the notebook to another Nichols algebra of diagonal type
##
## To compute the same objects for another finite-dimensional Nichols algebra of diagonal type with $n$ generators:
##
## 1. **Diagram (§7).** Give the vertex labels `vertexLabels`, the edge labels `edgeLabels` and the chosen entries `upperEntries` (indeterminates or numbers), and build `qm` with `SQG_BraidingFromDiagram`.
##    Every entry that is left as an indeterminate makes the computation slower (§7 gives the measured cost for this algebra).
## 2. **Root data (§8).** Give the list `rdeg` of the multidegrees of the positive roots in a convex order, their `heights` (here all $2$), the function `SQG_RootVectorsBy` (the braided commutators that define the root vectors)
##    and `SQG_RelsBy` (the defining relations, from Heckenberger's tables, from the literature or from the search of §9). §17 shows the same two functions for $A_3$.
## 3. **Quotient (§9).** Build the record `A` inline with `SGrobner`, `BaseQA`, `DimQA`; the dimension must be finite. Check the dimension and the Hilbert series against `SQG_PBWHilbert`.
##    `FindRelations` can be used to *discover* the relations when they are not known.
## 4. **PBW basis and blocks (§10).** `SQG_PBWExponents`, `PBWNormalForms`, `SQG_BlockBasis`, `SQG_BlockInverses`; check that $\det P$ is a Laurent unit.
## 5. **Nichols ideal (§11).** `DerMat` for each generator: the relations are annihilated (a) and the stacked ranks add up to $\dim-1$ (b).
## 6. **Matrices (§12–13), Verma module (§14), $c(\beta)$ (§15), simple quotient (§16).** Unchanged. Only the closed form of $c(\beta)$ has to be re-derived (the pattern of `SQG_RootFactor` is a guide, not a proof).
##
## Cases that need a coefficient field other than $\mathbb Q(q_{12},q_{23},q_{34})$ (roots of unity: `CF(n)`, or finite fields) also run through the same functions as long as the coefficients support `*` and `^-1`.
## The functions that use GBNP are kept without the prefix; the functions with prefix `SQG_` never call GBNP and are the candidates for a small package.
## Compared with the rank-3 notebook, the matrix functions work with the **block basis** record `PB` and **sparse matrices** (a $1024\times1024$ dense matrix would not be practical), so their signatures differ: `LeftMat(A, PB, x)`, `DerMat(A, PB, i, qm)`, `YMat(A, PB, i, qm, kappa)`.
##
## ### Quick reference
##
## | function | purpose | new with respect to the rank-3 notebook |
## |---|---|---|
## | `SQG_MulPoly(p, r)`, `SQG_AddPoly(p, r, c)`, `SQG_Gen(i)`, `SQG_Product(list)` | product, combination, generators and products of GBNP polynomials | same |
## | `SQG_BraidingFromDiagram(d, edge, upper)`, `SQG_Chi(qm, a, b)` | braiding matrix from the diagram; the bicharacter $\chi$ | same |
## | `SQG_PolyOps`, `SQG_SpOps`, `SQG_AdCBy(ops, qm, x, a, y, b)`, `SQG_AdC` | braided commutator for polynomials and for sparse matrices | `SQG_SpOps` replaces `SQG_MatOps` |
## | `SQG_RootVectorsBy(ops, qm, g)`, `SQG_RelsBy(ops, qm, r)` (+ `SQG_RootVectors`, `SQG_RelsOf`) | **type-specific:** root vectors and defining relations | data of $A_4$ |
## | `FindRelations(qm, n, field, maxdeg, bound)`, `NormalWordsOfDegree(lms, d)` (GBNP) | search of the minimal relations by multidegree | new |
## | `SQG_PBWExponents`, `SQG_PBWDegree`, `SQG_PBWElement`, `SQG_PBWName`, `SQG_PBWHilbert` | PBW basis, its degrees, names and Hilbert series | same |
## | `PBWNormalForms(A, roots, exps)` (GBNP) | normal forms of the PBW elements, each from the previous one | new |
## | `SQG_BlockBasis(A, nfs, degs)`, `SQG_BlockInverses(PB)` | change of basis by multidegree blocks (and their inverses) | new (replaces `CoordMat`) |
## | `SQG_SkewDer(i, p, qm)`, `SQG_MultiDegree`, `SQG_RelationDegree` | skew derivations and degrees | same |
## | `SQG_IsLaurentUnit(f)`, `SQG_IsLaurent(f)` | units / Laurent polynomials | same |
## | `SQG_Cancel(f)` | rational functions in lowest terms (gcd cancellation) | same (`SQG_CancelMat` is not needed) |
## | `SQG_SpMul`, `SQG_SpAdd`, `SQG_SpApply`, `SQG_SpIdentity`, `SQG_SpDiagonal`, `SQG_SpMap`, `SQG_SpNnz`, `SQG_SpIsZero`, `SQG_SpGradedOK`, `SQG_SpBlock`, `SQG_SpShow`, `SQG_SpFromDense`, `SQG_SpToDense` | sparse matrices (column lists) | new |
## | `SQG_SpecializeEntry(x, indets, vals)`, `SQG_SpSpecialize(M, indets, vals)` | substitute numerical values | new (replaces `SQG_SpecializeAt`) |
## | `NormalCoords(A, p)` (GBNP) | coordinates in the normal monomials | same |
## | `ActionMat(A, PB, act)`, `LeftMat(A, PB, x)`, `DerMat(A, PB, i, qm)` (GBNP) | sparse matrix of a homogeneous map; left multiplication; skew derivation | new signature (sparse, blocks) |
## | `SQG_StackedRanks(D, PB, zero)` | rank of the stacked derivations in each multidegree | new |
## | `SQG_DecreasingProduct(ops, r)`, `SQG_SpApplyPBW(e, Lroot, one)` | product of the root vectors in decreasing order; PBW element applied to $1$ | same idea (sparse) |
## | `RunPipeline(qv, exps, degs)` (GBNP) | recompute everything from scratch at numerical values | new signature |
## | `SQG_YAction(i, p, qm, kappa)`, `YMat(A, PB, i, qm, kappa)` (GBNP), `SQG_KMatrices(qm, kappa, degs)` | action and matrix of $y_i$ on the Verma module; the matrices $K_i$ | new signature |
## | `SQG_RootFactor(qm, kappa, b)` | the factor of $c(\beta)$ of the root of multidegree $b$ | same |
## | `CheckAtValues(qv)` (GBNP) | the pipeline of §8–§15 at numerical values of all the entries of the braiding | new |
## | `SQG_SimpleQuotient(Yn, PB)`, `SQG_HilbertByHeight(S)`, `SQG_FirstDrop(S)` | simple quotient $\mathsf L(\beta)$: dimensions by multidegree, Hilbert series, first singular degree | blocks instead of dense matrices |
#############################################################################
