#############################################################################
##
##  GENERATED FILE - DO NOT EDIT BY HAND.
##  Source notebook: notebook/nichols_dim_64_documented_sqg.ipynb
##  The file is regenerated with `make gap` (scripts/nb2g.py).
##
#############################################################################

#############################################################################
##  [cell 1, markdown]
##
## # Nichols Algebras of Diagonal Type $A_3$
#############################################################################

#############################################################################
##  [cell 2, markdown]
##
## ## The case $q=-1$ — Dimension 64, with generic parameters $q_{12}, q_{23}, q_{13}$ (GAP + GBNP)
#############################################################################

#############################################################################
##  [cell 3, markdown]
##
## This notebook is the rank-3 counterpart of `nichols_dim_8_documented_sqg.ipynb`. It computes the **regular representation**
## of the Nichols algebra $\mathcal B(V)$ defined in §1 **with $q_{12},q_{23},q_{13}$ indeterminates**: every number below is an
## element of the field of rational functions $\mathbb Q(q_{12},q_{23},q_{13})$.
#############################################################################

#############################################################################
##  [cell 4, markdown]
##
## The other entries of the braiding are *not* parameters, they
## are forced: $q_{21}=-q_{12}^{-1}$, $q_{32}=-q_{23}^{-1}$ and $q_{31}=q_{13}^{-1}$. A value of the parameters is plugged in only when (and if) it is needed.
#############################################################################

#############################################################################
##  [cell 5, markdown]
##
## ## Computational Approach
##
## - **General framework:** the methods developed for rank 2 extend to arbitrary rank.
## - **Diagonal braiding:** all constructions are parametrized by the braiding matrix $\texttt{qm}$.
## - **Computational tools:** GBNP, skew derivations, PBW bases and Verma modules.
## - **Rank 3:** emphasis on the new relations and constructions arising in this case.
##
## *The rank-2 case is recovered using the same implementation (see §17).*
#############################################################################

#############################################################################
##  [cell 6, markdown]
##
## The notebook does the following:
##
## 1. §5–8 sets up GBNP, the general tools (prefix `SQG_`), the parameters and the braiding, the six root vectors and the eight defining relations;
## 2. §9 computes a Gröbner basis, the dimension, the Hilbert series and the normal monomials, and shows why the eighth relation is needed;
## 3. §10 builds the PBW basis and checks that it is a basis for **every** nonzero value of the parameters (the change-of-basis matrix has a unit determinant);
## 4. §11 **proves by computation that the algebra defined by the relations is exactly $\mathcal B(V)$** (skew derivations; this step was taken from the literature in rank 2);
#############################################################################

#############################################################################
##  [cell 7, markdown]
##
## 5. §12 gives the **matrices of left multiplication by $x_1,x_2,x_3$** in the PBW basis over $\mathbb Q(q_{12},q_{23},q_{13})$ and checks them (relations, grading, regular representation);
## 6. §13 turns them into numerical matrices for any value of the parameters, cross-checked against a from-scratch computation;
## 7. §14–15 go to the **Verma module** $\mathsf V(\beta)=\mathcal B(V)\otimes\Bbbk_\beta$: the matrices of $y_1,y_2,y_3$ and $K_i$ with symbolic $\kappa_1,\kappa_2,\kappa_3$, the product $y_{\mathrm{top}}x_{\mathrm{top}}$ and its closed form $c(\beta)$;
## 8. §16 computes the simple quotient $\mathsf L(\beta)$ and shows that each of the six factors of $c(\beta)$ corresponds to one positive root;
## 9. §17 recomputes rank 2 with the same functions; §18 explains how to adapt the notebook and lists the functions (the starting point of a small package).
#############################################################################

#############################################################################
##  [cell 8, markdown]
##
## ## 1. The braided vector space
##
## Let $V$ be a braided vector space of **diagonal type** with basis $x_1,x_2,x_3$ and braiding
## $$c(x_i\otimes x_j)=q_{ij}\,x_j\otimes x_i ,\qquad
## (q_{ij})=\begin{pmatrix}-1 & q_{12} & q_{13}\\ q_{21} & -1 & q_{23}\\ q_{31} & q_{32} & -1\end{pmatrix},\qquad
## q_{12}q_{21}=-1,\quad q_{23}q_{32}=-1,\quad q_{13}q_{31}=1 .$$
##
## **Generalized Dynkin diagram** (Heckenberger): three vertices labelled $q_{ii}=-1$; the edges $1\!-\!2$ and $2\!-\!3$ are labelled
## $\tilde q_{12}=q_{12}q_{21}=-1$ and $\tilde q_{23}=q_{23}q_{32}=-1$; there is **no edge** between $1$ and $3$ because $q_{13}q_{31}=1$.
## ```
##   -1          -1          -1       vertex labels: q11 = q22 = q33 = -1
##    o-----------o-----------o
##    1    -1     2    -1     3       edge labels: q12*q21 = -1, q23*q32 = -1
##                                    (no edge between 1 and 3)
## ```
#############################################################################

#############################################################################
##  [cell 9, markdown]
##
## ## 2. Name of this Nichols algebra
##
## * **Cartan type $A_3$ at $q=-1$.** A diagonal braiding is of Cartan type if $q_{ii}=q$ and $q_{ij}q_{ji}=q_{ii}^{a_{ij}}$ for a Cartan matrix $(a_{ij})$.
##   Here $q=-1$ (a root of unity of order $N=2$), $a_{12}=a_{23}=-1$ and $a_{13}=0$. Hence $\mathcal B(V)\simeq u_q^{+}(\mathfrak{sl}_4)$ for $q=-1$:
##   the positive part of the (Lusztig) **small quantum group of $\mathfrak{sl}_4$** at a 2nd root of unity, and
##   $$\dim\mathcal B(V)=N^{|\Phi^+|}=2^6=64 .$$
## * The dimension and the Hilbert series do **not** depend on $q_{12},q_{23},q_{13}$: all braidings with the same $q_{ii}$ and the same $q_{ij}q_{ji}$ are twist-equivalent.
##   The *matrices* do depend on them, and that dependence is what this notebook computes.
## * The relation with the super types at $q=-1$ is commented in the rank-2 notebook; it plays no role here.
#############################################################################

#############################################################################
##  [cell 10, markdown]
##
## ## 3. Structure
#############################################################################

#############################################################################
##  [cell 11, markdown]
##
## * **Positive roots**, in a *convex order* (the one given by the reduced expression $w_0=s_1s_2s_3s_1s_2s_1$), with their root vectors,
##   where $\mathrm{ad}_c(x)(y)=xy-\chi(\deg x,\deg y)\,yx$ is the braided commutator and $\chi(a,b)=\prod_{i,j}q_{ij}^{a_ib_j}$:
#############################################################################

#############################################################################
##  [cell 12, markdown]
##
## | root $\beta$ | multidegree | root vector $x_\beta$ | $q_{\beta\beta}$ |
## |---|---|---|---|
## | $\alpha_1$ | $(1,0,0)$ | $x_1$ | $-1$ |
## | $\alpha_1+\alpha_2$ | $(1,1,0)$ | $x_{12}=\mathrm{ad}_c(x_1)(x_2)=x_1x_2-q_{12}\,x_2x_1$ | $-1$ |
## | $\alpha_1+\alpha_2+\alpha_3$ | $(1,1,1)$ | $x_{123}=\mathrm{ad}_c(x_1)(x_{23})$ | $-1$ |
## | $\alpha_2$ | $(0,1,0)$ | $x_2$ | $-1$ |
## | $\alpha_2+\alpha_3$ | $(0,1,1)$ | $x_{23}=\mathrm{ad}_c(x_2)(x_3)=x_2x_3-q_{23}\,x_3x_2$ | $-1$ |
## | $\alpha_3$ | $(0,0,1)$ | $x_3$ | $-1$ |
#############################################################################

#############################################################################
##  [cell 13, markdown]
##
## * Since $q_{\beta\beta}=-1$ for the six roots, every root vector has height 2: $x_\beta^2=0$.
## * **Defining relations** (eight, one in each of the multidegrees listed):
##
## | relation | multidegree |
## |---|---|
## | $x_1^2=0,\quad x_2^2=0,\quad x_3^2=0$ | $(2,0,0),\ (0,2,0),\ (0,0,2)$ |
## | $x_1x_3-q_{13}\,x_3x_1=0$ ($=\mathrm{ad}_c(x_1)(x_3)$: the vertices $1$ and $3$ are not joined) | $(1,0,1)$ |
## | $x_{12}^2=0,\quad x_{23}^2=0$ | $(2,2,0),\ (0,2,2)$ |
## | $[x_{12},x_{23}]_c+2q_{12}\,x_2x_{123}=0$, where $[a,b]_c=ab-\chi(\deg a,\deg b)\,ba$ | $(1,2,1)$ |
## | $x_{123}^2=0$ | $(2,2,2)$ |
#############################################################################

#############################################################################
##  [cell 14, markdown]
##
##   The relation in degree $(1,2,1)$ is **not** a consequence of the other seven (§9 shows it), and it is the only one that is not a "square of a root vector" or a Serre-type relation.
##
## * **PBW basis** (decreasing convex order, the analogue of $x_2^a x_{12}^b x_1^c$ of rank 2):
##   $$x_3^{e_6}\,x_{23}^{e_5}\,x_2^{e_4}\,x_{123}^{e_3}\,x_{12}^{e_2}\,x_1^{e_1},\qquad e_k\in\{0,1\}\quad(64\text{ elements}).$$
## * **Hilbert series** $(1+t)^3(1+t^2)^2(1+t^3)=1+3t+5t^2+8t^3+10t^4+10t^5+10t^6+8t^7+5t^8+3t^9+t^{10}$: the top degree is $10$, spanned by the product of all six root vectors.
## * $\mathbb Z^3$-grading: $\deg x_i=\varepsilon_i$.
#############################################################################

#############################################################################
##  [cell 15, markdown]
##
## ## 4. Conventions for the matrices
##
## The PBW elements are listed in the order of **increasing total degree, then multidegree, then exponent vector** $(e_1,\dots,e_6)$ (lexicographic):
## the first one is $1$ and the last one (number 64) is the top element $x_3x_{23}x_2x_{123}x_{12}x_1$.
## The matrix $L_x$ of left multiplication by $x$ acts on **column** coordinate vectors: column $j$ of $L_x$ is the coordinate vector of $x\cdot e_j$.
## (Take the transpose if row vectors are preferred.)
##
## In the code, $q_{ij}$ is `qm[i][j]`, the indeterminates are `q12`, `q23`, `q13`, and the generators are the GBNP letters `1`, `2`, `3` (printed `x1`, `x2`, `x3`).
#############################################################################

#############################################################################
##  [cell 16, markdown]
##
## ## 5. Setup: GBNP and a small patch
##
## **Loading.** `LoadPackage("GBNP")` loads the non-commutative Gröbner basis package.
##
## **The patch.** GBNP normalizes polynomials by dividing the *list of coefficients* by its first entry (`pol[2] / pol[2][1]` inside `MkMonicNP`); GAP defines
## "list divided by scalar" only for numbers, so with coefficients in $\mathbb Q(q_{12},q_{23},q_{13})$ GBNP stops with *"no method found for `/`"*.
## Multiplying by the inverse (`pol[2] * pol[2][1]^-1`) is the same operation and works over any field, so that single function is re-defined (as in the rank-2 notebook).
## For rational coefficients the result is identical to the original.
#############################################################################

# --- [cell 17, code] ---
# Wider output, because entries such as -q12^-2 are wider than plain numbers.
SizeScreen([ 4096, 4096 ]);

# --- [cell 18, code] ---
# Load the non-commutative Groebner basis package.
if LoadPackage("GBNP") <> true then
    Error("The GAP package GBNP is not installed.");
fi;

#############################################################################
##  [cell 19, markdown]
##
## `MkMonicNP(pol)` is the GBNP function that makes a polynomial monic. It is replaced by a version that multiplies by $c^{-1}$ instead of dividing by $c$: first the old definition is unbound, and then the new one is bound (next cell).
#############################################################################

# --- [cell 20, code] ---
# Patch: normalize a polynomial with  list * c^-1  instead of  list / c  (see the text above).
if IsBoundGlobal("MkMonicNP") then
    MakeReadWriteGlobal("MkMonicNP");
    UnbindGlobal("MkMonicNP");
fi;

# --- [cell 21, code] ---
BindGlobal("MkMonicNP", function(pol)
    if pol = [ [], [] ] then
        return pol;                                  # zero polynomial
    fi;
    if IsOne(pol[2][1]) then
        return pol;                                  # already monic
    fi;
    return [ pol[1], pol[2] * pol[2][1]^-1 ];        # divide by the first coefficient
end);;

#############################################################################
##  [cell 22, markdown]
##
## `Verify(description, condition)` prints a check and its result, and stops with an error if the condition is not `true`.
#############################################################################

# --- [cell 23, code] ---
# A tiny helper that prints a check and stops if it fails.
Verify := function(description, condition)
    Print("  ", description, ": ", condition, "\n");
    if condition <> true then
        Error("check failed: ", description);
    fi;
end;;

# --- [cell 24, code] ---
# Pretty-printing: generator 1 is shown as x1, generator 2 as x2, generator 3 as x3.
GBNP.ConfigPrint("x1", "x2", "x3");;

#############################################################################
##  [cell 25, markdown]
##
## ## 6. General tools (they do not depend on GBNP, nor on the rank)
#############################################################################

#############################################################################
##  [cell 26, markdown]
##
## The functions of this section carry the prefix `SQG_`: they use only GAP, never a GBNP function, and they take the braiding matrix `qm` as an argument,
## so they work for any number of generators.
##
## **Polynomials.** A non-commutative polynomial is a pair `[ monomials, coefficients ]`; a monomial is a list of generator indices (`[1,2]` is $x_1x_2$, and `[]` is the identity).
#############################################################################

#############################################################################
##  [cell 27, markdown]
##
## `SQG_MulPoly(p, r)` is the distributive product $p\,r$: the words are concatenated and the coefficients multiplied (no relation is applied).
#############################################################################

# --- [cell 28, code] ---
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

#############################################################################
##  [cell 29, markdown]
##
## `SQG_AddPoly(p, r, c)` is the combination $p+c\,r$ for a scalar $c$: the monomials of both are put together (like terms are not collected).
#############################################################################

# --- [cell 30, code] ---
# p + c * r  (c a scalar).
SQG_AddPoly := function(p, r, c)
    return [ Concatenation(p[1], r[1]), Concatenation(p[2], List(r[2], z -> c * z)) ];
end;;

#############################################################################
##  [cell 31, markdown]
##
## `SQG_Gen(i)` is the generator $x_i$ as a polynomial.
#############################################################################

# --- [cell 32, code] ---
# The generator x_i as a polynomial.
SQG_Gen := i -> [ [ [i] ], [ 1 ] ];;

#############################################################################
##  [cell 33, markdown]
##
## `SQG_Product(list)` is the product of a list of polynomials, from left to right; the empty product is $1$.
#############################################################################

# --- [cell 34, code] ---
# The product of a list of polynomials, from left to right.
SQG_Product := function(list)
    local result, p;
    result := [ [ [] ], [ 1 ] ];                    # the identity
    for p in list do
        result := SQG_MulPoly(result, p);
    od;
    return result;
end;;

# --- [cell 35, code] ---
# Example: x1 x2 - 3 x2 x1 .
x1 := SQG_Gen(1);;  x2 := SQG_Gen(2);;
p  := SQG_AddPoly(SQG_MulPoly(x1, x2), SQG_MulPoly(x2, x1), -3);;
PrintNP(p);

#############################################################################
##  [cell 36, markdown]
##
## **Braiding and braided commutators.** The braiding is given by a matrix $(q_{ij})$, and the bicharacter $\chi(a,b)=\prod_{i,j}q_{ij}^{a_ib_j}$ (for multidegrees $a,b$) defines the braided commutator $xy-\chi(a,b)\,yx$ of two elements of multidegrees $a$ and $b$.
#############################################################################

#############################################################################
##  [cell 37, markdown]
##
## `SQG_BraidingFromDiagram(d, edge, upper)` builds the matrix $(q_{ij})$ from the data of the diagram:
## `d[i]` is $q_{ii}$, `edge[i][j]` (for $i<j$) is the edge label $q_{ij}q_{ji}$, and `upper[i][j]` (for $i<j$) is the entry $q_{ij}$ that is chosen (an indeterminate or a number);
## then $q_{ji}=\mathrm{edge}_{ij}/q_{ij}$.
#############################################################################

# --- [cell 38, code] ---
# The braiding matrix (q_ij) from the generalized Dynkin diagram (at least two vertices).
#   d     : the vertex labels q_ii.
#   edge  : edge[i][j] = q_ij * q_ji  for i < j.
#   upper : upper[i][j] = q_ij        for i < j  
# (an indeterminate or a number); then q_ji = edge[i][j] / q_ij.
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

#############################################################################
##  [cell 39, markdown]
##
## `SQG_Chi(qm, a, b)` is $\chi(a,b)=\prod_{i,j}q_{ij}^{a_ib_j}$ for the multidegrees $a$ and $b$.
#############################################################################

# --- [cell 40, code] ---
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
##  [cell 41, markdown]
##
## `SQG_AdC(qm, x, a, y, b)` is the **braided commutator** $\mathrm{ad}_c(x)(y)=xy-\chi(a,b)\,yx$ of two polynomials $x$, $y$ of multidegrees $a$ and $b$.
#############################################################################

# --- [cell 42, code] ---
# Braided commutator x*y - chi(a,b) y*x of two polynomials of multidegrees a and b.
SQG_AdC := function(qm, x, a, y, b)
    return SQG_AddPoly(SQG_MulPoly(x, y), SQG_MulPoly(y, x), - SQG_Chi(qm, a, b));
end;;

#############################################################################
##  [cell 43, markdown]
##
## **Polynomials on matrices.** The root vectors and the relations are written only once, as polynomials. To see that some matrices $M_1,\dots,M_n$ satisfy them
## (the operators $L_{x_i}$ of §12 and $y_i$ of §14) one replaces each generator $x_i$ by $M_i$: `SQG_EvalPoly(p, M)` is the matrix $p(M_1,\dots,M_n)$, computed with the usual `*` and `+` of GAP.
#############################################################################

# --- [cell 44, code] ---
# The matrix p(M_1, ..., M_n): the polynomial p with every generator x_i replaced by the matrix M[i].
SQG_EvalPoly := function(p, M)
    local one, eval;
    one := IdentityMat(Length(M[1]), One(M[1][1][1]));
    # eval(words, cfs) = sum of cfs[k] * (product of the matrices of the letters of words[k]),
    # grouped by the first letter:  constant term + sum_i M[i] * (...)
    eval := function(words, cfs)
        local result, i, ks, rest;
        result := Sum(cfs{Filtered([1..Length(words)], k -> IsEmpty(words[k]))}) * one;
        for i in [1..Length(M)] do
            ks := Filtered([1..Length(words)], k -> not IsEmpty(words[k]) and words[k][1] = i);
            if not IsEmpty(ks) then
                rest := List(ks, k -> words[k]{[2..Length(words[k])]});
                if ForAll(rest, IsEmpty) then
                    result := result + Sum(cfs{ks}) * M[i];
                else
                    result := result + M[i] * eval(rest, cfs{ks});
                fi;
            fi;
        od;
        return result;
    end;
    return eval(p[1], p[2]);
end;;

# --- [cell 45, code] ---
# Example: the polynomial x1 x2 - 3 x2 x1 from above on the matrices x1 -> E12 and x2 -> E21 (so x1 x2 -> E11 and x2 x1 -> E22).
Display(SQG_EvalPoly(p, [ [ [0,1], [0,0] ], [ [0,0], [1,0] ] ]));

#############################################################################
##  [cell 46, markdown]
##
## ### Skew derivations
#############################################################################

#############################################################################
##  [cell 47, markdown]
##
## The Nichols algebra is $T(V)/\mathcal J$, where $\mathcal J$ is the largest ideal such that $\partial_i(\mathcal J)\subseteq\mathcal J$ for the skew derivations
## $\partial_1,\dots,\partial_n$ (with $\partial_i(x_j)=\delta_{i,j}$):
## $$\partial_i(xy)=x\,\partial_i(y)+\partial_i(x)\,(g_i\cdot y),\qquad g_i\cdot x_j=q_{ij}\,x_j .$$
## On a monomial $a_1\cdots a_m$ this gives $\partial_i(a_1\cdots a_m)=\sum_{k:\ a_k=i} a_1\cdots a_{k-1}\ \big(\prod_{l>k}q_{i,a_l}\big)\ a_{k+1}\cdots a_m$ (the letter $a_k$ is removed).
#############################################################################

#############################################################################
##  [cell 48, markdown]
##
## `SQG_SkewDer(i, p, qm)` is the skew derivation $\partial_i(p)$ of a polynomial $p$, by the formula above: every occurrence of the letter $i$ is deleted, with the factor given by the letters to its right.
#############################################################################

# --- [cell 49, code] ---
# Skew derivation d_i of a polynomial p, for the braiding matrix qm  (formula in the text above).
SQG_SkewDer := function(i, p, qm)
    local mons, cfs, m, k, w, s;
    mons := [];  
    cfs := [];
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

#############################################################################
##  [cell 50, markdown]
##
## `SQG_MultiDegree(w, n)` is the multidegree of a word $w$ in $n$ letters: the number of occurrences of each letter.
#############################################################################

# --- [cell 51, code] ---
# Multidegree of a word.
SQG_MultiDegree := function(w, n)
    return List([1..n], i -> Number(w, a -> a = i));
end;;

#############################################################################
##  [cell 52, markdown]
##
## `SQG_RelationDegree(r, n)` is the multidegree of a polynomial all of whose monomials have the same one, and `fail` otherwise.
#############################################################################

# --- [cell 53, code] ---
# Multidegree of a polynomial whose monomials all have the same one (fail otherwise).
SQG_RelationDegree := function(r, n)
    local degrees;
    degrees := Set(List(r[1], w -> SQG_MultiDegree(w, n)));
    if Length(degrees) = 1 then
        return degrees[1];
    fi;
    return fail;
end;;

#############################################################################
##  [cell 54, markdown]
##
## ### Printing matrices.
#############################################################################

#############################################################################
##  [cell 55, markdown]
##
## The matrices below have 64 rows and columns, but they are sparse.
#############################################################################

#############################################################################
##  [cell 56, markdown]
##
## `SQG_ShowNonzero(M)` prints only the nonzero entries of a matrix, as `(row,column) = value`.
#############################################################################

# --- [cell 57, code] ---
# Print the nonzero entries of a matrix as  (row,column) = value.
SQG_ShowNonzero := function(M)
    local i, j;
    for i in [1..Length(M)] do
        for j in [1..Length(M[i])] do
            if not IsZero(M[i][j]) then
                Print("  (", i, ",", j, ") = ", M[i][j], "\n");
            fi;
        od;
    od;
end;;

#############################################################################
##  [cell 58, markdown]
##
## `SQG_GradedOK(M, d, degs)` tests that $M$ is homogeneous of $\mathbb Z^n$-degree $d$ for the list `degs` of degrees of the basis vectors: an entry $(i,j)\neq0$ requires $\deg_i=\deg_j+d$.
#############################################################################

# --- [cell 59, code] ---
# M is homogeneous of degree d: the entry (i,j) is nonzero only if degs[i] = degs[j] + d.
SQG_GradedOK := function(M, d, degs)
    local i, j;
    for i in [1..Length(M)] do
        for j in [1..Length(M[i])] do
            if not IsZero(M[i][j]) and degs[i] <> degs[j] + d then
                return false;
            fi;
        od;
    od;
    return true;
end;;

#############################################################################
##  [cell 60, markdown]
##
## ### Cancelling fractions.
#############################################################################

#############################################################################
##  [cell 61, markdown]
##
## GAP does not always cancel the common factors of multivariate rational functions (an entry equal to $1$ can be stored as `q23^2/q23^2`).
## The matrix functions below apply the two functions of this section to their results, so that the printed entries are in lowest terms.
#############################################################################

#############################################################################
##  [cell 62, markdown]
##
## `SQG_Cancel(f)` is the rational function $f$ in lowest terms: numerator and denominator are divided by their gcd.
#############################################################################

# --- [cell 63, code] ---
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
##  [cell 64, markdown]
##
## `SQG_CancelMat(M)` applies `SQG_Cancel` to every entry of a matrix.
#############################################################################

# --- [cell 65, code] ---
SQG_CancelMat := M -> List(M, row -> List(row, SQG_Cancel));;

#############################################################################
##  [cell 66, markdown]
##
## **Tables.** Every table of this notebook is drawn by one function, `SQG_Table(t)`. The data are put in a record whose structure is the one the function expects:
##
## * `columns`: the list of the names of the columns (strings);
## * `rows`: the list of the rows, each one a list with one entry for each column (integers, fractions, strings, lists, ...);
## * `index` (optional): `true` for the row numbers $0,1,2,\dots$, or a list with one label for each row; without it there is no index column;
## * `title` (optional): a caption above the table.
#############################################################################

#############################################################################
##  [cell 67, markdown]
##
## In Jupyter the table is an HTML table in the style of pandas (a `DataFrame`); in plain GAP (the `.g` files, `make test`) the same table is printed as aligned text. To see a table, call `SQG_Table` as the **last statement of a cell**, ending with a single `;`.
#############################################################################

#############################################################################
##  [cell 68, markdown]
##
## `SQG_Table(t)` builds the table of the record `t`. It checks that every row has one entry for each column, and returns the HTML table together with its text version (a `JupyterRenderable`); when Jupyter is not there it prints the text version instead.
#############################################################################

# --- [cell 69, code] ---
# A table given as a record, shown as an HTML table in the style of pandas (aligned text without Jupyter).
SQG_Table := function(t)
    local cell, esc, nr, nc, labels, head, body, html, plain, widths, line, i, j;

    # The text of an entry: strings are shown as they are, everything else with String.
    cell := function(x)
        if IsStringRep(x) or (IsString(x) and not IsEmpty(x)) then
            return x;
        fi;
        return String(x);
    end;

    # The characters that have a meaning in HTML.
    esc := s -> ReplacedString(ReplacedString(ReplacedString(s, "&", "&amp;"), "<", "&lt;"), ">", "&gt;");

    if not (IsRecord(t) and IsBound(t.columns) and IsBound(t.rows)) then
        Error("SQG_Table: the argument must be a record with the components columns and rows");
    fi;
    nr := Length(t.rows);
    nc := Length(t.columns);
    if ForAny(t.rows, r -> Length(r) <> nc) then
        Error("SQG_Table: every row must have one entry for each of the ", nc, " columns");
    fi;

    # The labels of the rows: none, the numbers 0, 1, 2, ..., or the given list.
    labels := fail;
    if IsBound(t.index) then
        if t.index = true then
            labels := List([0..nr-1], String);
        elif IsList(t.index) then
            if Length(t.index) <> nr then
                Error("SQG_Table: index must have one label for each of the ", nr, " rows");
            fi;
            labels := List(t.index, cell);
        fi;
    fi;

    head := List(t.columns, cell);
    body := List(t.rows, r -> List(r, cell));
    if labels <> fail then
        head := Concatenation([ "" ], head);
        body := List([1..nr], i -> Concatenation([ labels[i] ], body[i]));
    fi;

    # The HTML table, with the same markup as pandas.
    html := "<table border=\"1\" class=\"dataframe\">\n";
    if IsBound(t.title) then
        Append(html, Concatenation("  <caption>", esc(cell(t.title)), "</caption>\n"));
    fi;
    Append(html, "  <thead>\n    <tr style=\"text-align: right;\">\n");
    for j in [1..Length(head)] do
        Append(html, Concatenation("      <th>", esc(head[j]), "</th>\n"));
    od;
    Append(html, "    </tr>\n  </thead>\n  <tbody>\n");
    for i in [1..nr] do
        Append(html, "    <tr>\n");
        for j in [1..Length(head)] do
            if labels <> fail and j = 1 then
                Append(html, Concatenation("      <th>", esc(body[i][j]), "</th>\n"));
            else
                Append(html, Concatenation("      <td>", esc(body[i][j]), "</td>\n"));
            fi;
        od;
        Append(html, "    </tr>\n");
    od;
    Append(html, "  </tbody>\n</table>");

    # The same table as aligned text: right-aligned columns separated by two blanks.
    widths := List([1..Length(head)], j -> Maximum(Concatenation([ Length(head[j]) ], List(body, r -> Length(r[j])))));
    line := r -> JoinStringsWithSeparator(List([1..Length(r)], j -> String(r[j], widths[j])), "  ");
    plain := "";
    if IsBound(t.title) then
        Append(plain, Concatenation(cell(t.title), "\n"));
    fi;
    Append(plain, line(head));
    for i in [1..nr] do
        Append(plain, Concatenation("\n", line(body[i])));
    od;

    if IsBoundGlobal("JupyterRenderable") then
        return ValueGlobal("JupyterRenderable")(rec(text\/plain := plain, text\/html := html), rec());
    fi;
    Print(plain, "\n");
end;

# --- [cell 70, code] ---
# Example: the format of the record (two rows of the rank-2 table of section 17).
SQG_Table(rec(
    title   := "A table: columns, rows, index and title",
    columns := [ "kappa1", "kappa2", "c", "Hilbert series of L", "dim" ],
    rows    := [ [ 2, 3, -7, [ 1, 2, 2, 2, 1 ], 8 ],
                 [ 2, -1/2, 0, [ 1, 2, 1, 0, 0 ], 4 ] ],
    index   := true ));

#############################################################################
##  [cell 71, markdown]
##
## ## 7. The parameters and the braiding matrix
#############################################################################

#############################################################################
##  [cell 72, markdown]
##
## `q12`, `q23` and `q13` are **indeterminates over $\mathbb Q$**; all computations take place in $\mathbb Q(q_{12},q_{23},q_{13})$.
## The diagram of §1 is encoded by the vertex labels, the edge labels and the three chosen entries.
#############################################################################

# --- [cell 73, code] ---
# Number of generators and the three indeterminates.
n   := 3;;
q12 := Indeterminate(Rationals, "q12");;
q23 := Indeterminate(Rationals, "q23");;
q13 := Indeterminate(Rationals, "q13");;

# --- [cell 74, code] ---
# The diagram of section 1:  vertex labels q_ii, edge labels 
# q_ij q_ji (i < j) and the chosen entries q_ij (i < j).
vertexLabels := [ -1, -1, -1 ];;

# --- [cell 75, code] ---
edgeLabels   := [ [ 0, -1,  1 ],
                  [ 0,  0, -1 ],
                  [ 0,  0,  0 ] ];;

# --- [cell 76, code] ---
upperEntries := [ [ 0, q12, q13 ],
                  [ 0,  0,  q23 ],
                  [ 0,  0,  0   ] ];;

# --- [cell 77, code] ---
# The braiding matrix (q_ij).
qm := SQG_BraidingFromDiagram(vertexLabels, edgeLabels, upperEntries);;

# --- [cell 78, code] ---
Display(qm);

# --- [cell 79, code] ---
Verify("q12 q21 = -1", IsZero(qm[1][2] * qm[2][1] + 1));
Verify("q23 q32 = -1", IsZero(qm[2][3] * qm[3][2] + 1));
Verify("q13 q31 =  1", IsZero(qm[1][3] * qm[3][1] - 1));

#############################################################################
##  [cell 80, markdown]
##
## ## 8. Root vectors and defining relations
#############################################################################

#############################################################################
##  [cell 81, markdown]
##
## The list of root multidegrees `rdeg`, the heights, and the two functions `SQG_RootVectors` and `SQG_RelsOf` are the **only part of the notebook that is specific to this algebra**
## (see §18): everything else takes them as data. `SQG_RootVectors(qm)` returns the root vectors in convex order $(x_1,x_{12},x_{123},x_2,x_{23},x_3)$ as polynomials of the free algebra,
## and `SQG_RelsOf(qm)` returns the eight defining relations of §3. To evaluate them on matrices (§12, §15), `SQG_EvalPoly` replaces the generators by the matrices.
#############################################################################

#############################################################################
##  [cell 82, markdown]
##
## **Generators:** $x_1,x_2,x_3$.
##
## **Positive roots (convex order):**
## $$
## \boxed{x_1,\ x_{12},\ x_{123},\ x_2,\ x_{23},\ x_3}
## $$
##
## **Algebraic data:** `rdeg`, root heights and eight defining relations, including
## $$
## x_i^2=0,\qquad x_{12}^2=x_{23}^2=x_{123}^2=0.
## $$
##
## **Implementation:**
## - `SQG_RootVectors(qm)`
## - `SQG_RelsOf(qm)`
##
## *On matrices: `SQG_EvalPoly(p, M)`.*
#############################################################################

# --- [cell 83, code] ---
# Multidegrees of the positive roots (convex order) 
# and the heights of the root vectors (x_beta^2 = 0).
rdeg    := [ [1,0,0], [1,1,0], [1,1,1], [0,1,0], [0,1,1], [0,0,1] ];;
heights := [ 2, 2, 2, 2, 2, 2 ];;

#############################################################################
##  [cell 84, markdown]
##
## `SQG_RootVectors(qm)` returns the six root vectors $(x_1,x_{12},x_{123},x_2,x_{23},x_3)$ (convex order) as polynomials:
## $x_{12}=\mathrm{ad}_c(x_1)(x_2)$, $x_{23}=\mathrm{ad}_c(x_2)(x_3)$ and $x_{123}=\mathrm{ad}_c(x_1)(x_{23})$.
#############################################################################

# --- [cell 85, code] ---
# The root vectors x1, x12, x123, x2, x23, x3
# (convex order) as polynomials of the free algebra.
SQG_RootVectors := function(qm)
    local g, g12, g23, g123;
    g    := List([1..3], SQG_Gen);
    g12  := SQG_AdC(qm, g[1], [1,0,0], g[2], [0,1,0]);       # ad_c(x1)(x2)
    g23  := SQG_AdC(qm, g[2], [0,1,0], g[3], [0,0,1]);       # ad_c(x2)(x3)
    g123 := SQG_AdC(qm, g[1], [1,0,0], g23,  [0,1,1]);       # ad_c(x1)(x23)
    return [ g[1], g12, g123, g[2], g23, g[3] ];
end;;

#############################################################################
##  [cell 86, markdown]
##
## `SQG_RelsOf(qm)` returns the eight defining relations, by increasing multidegree: $x_1^2$, $x_2^2$, $x_3^2$, $x_1x_3-q_{13}x_3x_1$, $x_{12}^2$, $x_{23}^2$,
## $[x_{12},x_{23}]_c+2q_{12}\,x_2x_{123}$ and $x_{123}^2$.
#############################################################################

# --- [cell 87, code] ---
# The eight defining relations (listed by increasing multidegree) as polynomials.
SQG_RelsOf := function(qm)
    local r, sq;
    r  := SQG_RootVectors(qm);
    sq := a -> SQG_MulPoly(a, a);
    return [ sq(r[1]), sq(r[4]), sq(r[6]),                             # x1^2, x2^2, x3^2
             SQG_AdC(qm, r[1], [1,0,0], r[6], [0,0,1]),                # x1 x3 - q13 x3 x1
             sq(r[2]), sq(r[5]),                                       # x12^2, x23^2
             SQG_AddPoly(SQG_AdC(qm, r[2], [1,1,0], r[5], [0,1,1]),    # [x12, x23]_c + 2 q12 x2 x123
                         SQG_MulPoly(r[4], r[3]), 2 * qm[1][2]),
             sq(r[3]) ];                                               # x123^2
end;;

# --- [cell 88, code] ---
roots := SQG_RootVectors(qm);;
rels  := SQG_RelsOf(qm);;
rootNames := [ "x1", "x12", "x123", "x2", "x23", "x3" ];;

# --- [cell 89, code] ---
for k in [1..6] do
    Print("  ", rootNames[k], " =");  
    PrintNP(roots[k]);  
od;

# --- [cell 90, code] ---
Verify("q_beta,beta = -1 for the six positive roots", ForAll(rdeg, b -> IsZero(SQG_Chi(qm, b, b) + 1)));
Verify("each relation is homogeneous (all its monomials have one multidegree)",
    ForAll(rels, r -> SQG_RelationDegree(r, n) <> fail));

# --- [cell 91, code] ---
Print("  multidegrees of the eight relations: ", List(rels, r -> SQG_RelationDegree(r, n)), "\n");

#############################################################################
##  [cell 92, markdown]
##
## ## 9. Gröbner basis, dimension, Hilbert series and normal monomials
#############################################################################

#############################################################################
##  [cell 93, markdown]
##
## **Free algebra:**
## $
## \mathbb Q(q_{12},q_{23},q_{13})\langle x_1,x_2,x_3\rangle
## $
## 4
## **Monomial order:** length-lexicographic, with $x_1<x_2<x_3$.
##
## **Gröbner basis:**
## $
## I=\langle\text{eight defining relations}\rangle
## \quad\xrightarrow{\texttt{SGrobner}}\quad \texttt{GB}.
## $
#############################################################################

#############################################################################
##  [cell 94, markdown]
##
## `SGrobner` computes a (reduced) Gröbner basis of the ideal generated by the relations for the length-lexicographic order with $x_1<x_2<x_3$.
## The data of the algebra $\mathbb Q(q_{12},q_{23},q_{13})\langle x_1,x_2,x_3\rangle/I$ (the Gröbner basis `GB`, the normal monomials `B`, the dimension `dim`
## and the `one` of the coefficient field) is bundled **by hand** into a record `A`, so that the later functions (`NormalCoords`, `LeftMat`, ...) work for *any* quotient algebra.
## The three GBNP calls (`SGrobner`, `BaseQA`, `DimQA`) appear explicitly in one cell; everything after it only reads the record `A`.
#############################################################################

# --- [cell 95, code] ---
PrintNPList(rels);;

#############################################################################
##  [cell 96, markdown]
##
## **Quotient algebra:**
## $
## A=\mathbb Q(q_{12},q_{23},q_{13})
## \langle x_1,x_2,x_3\rangle/I.
## $
#############################################################################

# --- [cell 97, code] ---
# Build the quotient data inline.
#   GB  : reduced Groebner basis of the relations.
#   B   : normal monomials (BaseQA with degree bound 0 means "all normal monomials"; the quotient must be finite-dimensional).
#   one : the "one" of the coefficient field (used to put every coordinate in that field).
GB := SGrobner(rels);;
B  := List(BaseQA(GB, n, 0), p -> p[1][1]);;

#############################################################################
##  [cell 98, markdown]
##
## **Computational data:** `GB`, normal monomials `B`, dimension `dim` and field unit `one`, bundled in the record `A`.
#############################################################################

# --- [cell 99, code] ---
A  := rec( GB := GB, B := B, dim := DimQA(GB, n), one := One(q12) );;

# --- [cell 100, code] ---
Print("Groebner basis (", Length(A.GB), " elements):\n");
PrintNPList(A.GB);
Print("\nDimension of the Nichols algebra = ", A.dim, "\n");

# --- [cell 101, code] ---
# Hilbert series: number of normal monomials of each degree.
hilb := List([0..Maximum(List(A.B, Length))], d -> Number(A.B, m -> Length(m) = d));;
Print("Dimension by degree (0,1,2,...): ", hilb, "\n");

#############################################################################
##  [cell 102, markdown]
##
## `SQG_NicholsGradingData(A)` returns, for each degree $d$, a record with the degree and the number of normal monomials of that degree (the graded dimension).
#############################################################################

# --- [cell 103, code] ---
SQG_NicholsGradingData := function(A)
    local maxDegree, gradingData;

    maxDegree := Maximum(List(A.B, Length));

    gradingData := List([0..maxDegree], d ->
        rec(
            graded_i := d,
            dimBi := Number(A.B, m -> Length(m) = d)
        )
    );

    return gradingData;
end;

# --- [cell 104, code] ---
NicholsGradingData := SQG_NicholsGradingData(A);;

#############################################################################
##  [cell 105, markdown]
##
## `SQG_PrintNicholsGradingData(gradingData)` prints those graded dimensions as a table, with their sum.
#############################################################################

# --- [cell 106, code] ---
SQG_PrintNicholsGradingData := function(gradingData)
    local totalDim, maxDegree, r;

    totalDim := Sum(gradingData, r -> r.dimBi);
    maxDegree := Maximum(List(gradingData, r -> r.graded_i));
    Print("\n");
    Print("Nichols algebra: graded dimensions\n");
    Print("-----------------------------------\n");
    Print("  Degree    Dimension\n");
    Print("  ------    ---------\n");
    for r in gradingData do
        Print(
            "  ",
            String(r.graded_i),
            "         ",
            String(r.dimBi),
            "\n"
        );
    od;
    Print("  ------    ---------\n");
    Print("  Total     ", totalDim, "\n");
    Print("-----------------------------------\n");
end;

# --- [cell 107, code] ---
SQG_PrintNicholsGradingData(NicholsGradingData);

#############################################################################
##  [cell 108, markdown]
##
## The same graded dimensions as a table drawn by `SQG_Table`: one column for each degree $d$, and the total at the end.
#############################################################################

# --- [cell 109, code] ---
SQG_Table(rec(
    columns := Concatenation([ "degree" ], List(NicholsGradingData, r -> String(r.graded_i)), [ "total" ]),
    rows    := [ Concatenation([ "dim" ], List(NicholsGradingData, r -> r.dimBi), [ Sum(NicholsGradingData, r -> r.dimBi) ]) ] ));

#############################################################################
##  [cell 110, markdown]
##
## The leading monomials of the Gröbner basis are
## $$\begin{aligned}&x_1^2,\ x_2^2,\ x_3x_1,\ x_3^2,\, &x_2x_1x_2x_1,\, x_3x_2x_1x_2,\, x_3x_2x_3x_2,\, x_3x_2x_1x_3x_2x_1,\end{aligned}$$
## and the normal monomials are the words that contain none of them.
## The expected Hilbert series is the product $\prod_{\beta\in\Phi^+}(1+t^{|\beta|})$, computed by `SQG_PBWHilbert(lengths, heights)` (the product of $1+t^{|\beta|}+\dots+t^{(h_\beta-1)|\beta|}$).
#############################################################################

# --- [cell 111, code] ---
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

# --- [cell 112, code] ---
Verify("dim = 64", A.dim = 64);
Verify("Groebner basis: leading monomials x1^2, x2^2, x3x1, x3^2, x2x1x2x1, x3x2x1x2, x3x2x3x2, x3x2x1x3x2x1",
       Set(List(A.GB, g -> g[1][1])) = Set([ [1,1], [2,2], [3,1], [3,3], [2,1,2,1], [3,2,1,2], [3,2,3,2], [3,2,1,3,2,1] ]));
Verify("Hilbert series = prod (1 + t^|beta|) over the six positive roots",
       hilb = SQG_PBWHilbert(List(rdeg, Sum), heights));
Verify("Hilbert series = [1,3,5,8,10,10,10,8,5,3,1]", hilb = [1,3,5,8,10,10,10,8,5,3,1]);

#############################################################################
##  [cell 113, markdown]
##
## ### Coordinates in the normal monomials
##
## These functions use GBNP (`StrongNormalFormNP`), so they have no prefix.
#############################################################################

#############################################################################
##  [cell 114, markdown]
##
## `NormalCoords(A, p)` reduces `p` to its normal form modulo the Gröbner basis and returns its coordinate vector in the basis `A.B` of normal monomials.
#############################################################################

# --- [cell 115, code] ---
# Coordinates of a polynomial p (mod the ideal) in the basis A.B of normal monomials.
NormalCoords := function(A, p)
    local nf, v, i;
    nf := StrongNormalFormNP(p, A.GB);
    v  := ListWithIdenticalEntries(Length(A.B), 0 * A.one);     # zero vector in the coefficient field
    for i in [1..Length(nf[1])] do
        v[Position(A.B, nf[1][i])] := nf[2][i] * A.one;
    od;
    return v;
end;;

#############################################################################
##  [cell 116, markdown]
##
## `CoordMat(A, basis)` stacks these vectors as rows: the **change-of-basis matrix** $P$ from the normal monomials to `basis`
## (row $i$ = coordinates of `basis[i]` in `A.B`).
#############################################################################

# --- [cell 117, code] ---
# Change-of-basis matrix: row i = coordinates of basis[i] in the normal monomials.
CoordMat := function(A, basis)
    return List(basis, e -> NormalCoords(A, e));
end;;

#############################################################################
##  [cell 118, markdown]
##
## ### Why the eighth relation is needed
##
## The seven relations that are squares of root vectors or Serre-type ($x_i^2$, $x_1x_3-q_{13}x_3x_1$, $x_{12}^2$, $x_{23}^2$, $x_{123}^2$) do **not** define $\mathcal B(V)$:
## in multidegree $(1,2,1)$ the quotient by them is too big. The cell counts the normal words of that multidegree for the quotient by seven relations and by all eight
## (`SGrobnerTrunc` is the Gröbner basis truncated at the degree of the multidegree, $4$; the count is done at the numerical values $q_{12}=2,\ q_{23}=3,\ q_{13}=5$, which is enough to
## show that the seven relations alone do not suffice), and compares with the number of normal monomials of that multidegree in the generic computation above.
#############################################################################

#############################################################################
##  [cell 119, markdown]
##
## `CountNormalWords(rl, target)` is the number of normal words of multidegree `target` for the quotient by the relations `rl`: it computes the Gröbner basis truncated at the degree of the target (`SGrobnerTrunc`) and counts the words of that multidegree that contain no leading monomial.
#############################################################################

# --- [cell 120, code] ---
# Number of normal words of multidegree target, for the quotient by rl (Groebner basis truncated at the length of the words).
CountNormalWords := function(rl, target)
    local m, G, lms, count, w;
    m   := Length(target);
    G   := SGrobnerTrunc(rl, Sum(target), ListWithIdenticalEntries(m, 1));
    lms := LMonsNP(G);
    count := 0;
    for w in Tuples([1..m], Sum(target)) do
        if SQG_MultiDegree(w, m) = target
           and not ForAny(lms, mon -> ForAny([1..Length(w) - Length(mon) + 1], k -> w{[k..k + Length(mon) - 1]} = mon)) then
            count := count + 1;
        fi;
    od;
    return count;
end;;

# --- [cell 121, code] ---
# Numerical values of the parameters (q12, q23, q13) = (2, 3, 5).
qmNum   := SQG_BraidingFromDiagram(vertexLabels, edgeLabels, [ [0, 2, 5], [0, 0, 3], [0, 0, 0] ]);;
relsNum := SQG_RelsOf(qmNum);;

# --- [cell 122, code] ---
dim121 := Number(A.B, w -> SQG_MultiDegree(w, n) = [1,2,1]);;

# --- [cell 123, code] ---
Print("  normal monomials of multidegree (1,2,1) in the generic computation: ", dim121, "\n");
Print("  normal words of multidegree (1,2,1), seven relations:  ", CountNormalWords(relsNum{[1,2,3,4,5,6,8]}, [1,2,1]), "\n");
Print("  normal words of multidegree (1,2,1), eight relations:  ", CountNormalWords(relsNum, [1,2,1]), "\n");
Verify("the eighth relation is necessary (5 words without it, 4 with it)",
       CountNormalWords(relsNum{[1,2,3,4,5,6,8]}, [1,2,1]) = 5 and CountNormalWords(relsNum, [1,2,1]) = dim121);

#############################################################################
##  [cell 124, markdown]
##
## ## 10. The PBW basis and the change of coordinates
#############################################################################

#############################################################################
##  [cell 125, markdown]
##
## For the exponent vectors $e=(e_1,\dots,e_6)$, $0\le e_k<h_k$ (here $h_k=2$), the PBW element is $x_{\beta_6}^{e_6}\cdots x_{\beta_1}^{e_1}$ (decreasing convex order).
#############################################################################

#############################################################################
##  [cell 126, markdown]
##
## `SQG_PBWDegree(e, rdeg)` is the multidegree $\sum_k e_k\beta_k$ of the PBW element with exponent vector $e$.
#############################################################################

# --- [cell 127, code] ---
# Multidegree  sum_k e_k * beta_k  of the PBW element with exponent vector e.
SQG_PBWDegree := function(e, rdeg)
    return Sum([1..Length(e)], k -> e[k] * rdeg[k]);
end;;

#############################################################################
##  [cell 128, markdown]
##
## `SQG_PBWExponents(heights, rdeg)` lists all the exponent vectors ($0\le e_k<h_k$), sorted as in §4: by total degree, then by multidegree, then by $e$.
#############################################################################

# --- [cell 129, code] ---
# All exponent vectors (0 <= e_k < heights[k]), sorted by total degree, then multidegree, then e itself.
SQG_PBWExponents := function(heights, rdeg)
    local exps;
    exps := Cartesian(List(heights, h -> [0..h-1]));
    SortBy(exps, e -> [ Sum(SQG_PBWDegree(e, rdeg)), SQG_PBWDegree(e, rdeg), e ]);
    return exps;
end;;

#############################################################################
##  [cell 130, markdown]
##
## `SQG_PBWElement(e, roots)` builds the PBW element $x_{\beta_m}^{e_m}\cdots x_{\beta_1}^{e_1}$ as a polynomial.
#############################################################################

# --- [cell 131, code] ---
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

#############################################################################
##  [cell 132, markdown]
##
## `SQG_PBWName(e, names)` gives a readable name, such as `x3x23x2x1`, for the PBW element with exponent vector $e$.
#############################################################################

# --- [cell 133, code] ---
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

# --- [cell 134, code] ---
pbwExps  := SQG_PBWExponents(heights, rdeg);;
degs     := List(pbwExps, e -> SQG_PBWDegree(e, rdeg));;          # Z^3-degrees of the basis vectors
pbw      := List(pbwExps, e -> SQG_PBWElement(e, roots));;
pbwNames := List(pbwExps, e -> SQG_PBWName(e, rootNames));;

# --- [cell 135, code] ---
Print("  first 12 basis elements: ", pbwNames{[1..12]}, "\n");
Print("  last 3 basis elements:   ", pbwNames{[62..64]}, "\n");

# --- [cell 136, code] ---
Verify("64 PBW elements; the first is 1 and the last is x3 x23 x2 x123 x12 x1",
       Length(pbw) = 64 and pbwExps[1] = [0,0,0,0,0,0] and pbwExps[64] = [1,1,1,1,1,1]);
Verify("each PBW element is homogeneous of the multidegree sum e_k beta_k",
       ForAll([1..64], i -> SQG_RelationDegree(pbw[i], n) = degs[i]));

#############################################################################
##  [cell 137, markdown]
##
## **The PBW elements are a basis for every nonzero value of the parameters.** Over $\mathbb Q(q_{12},q_{23},q_{13})$ the 64 elements are a basis iff $\det P\neq0$; they are a basis for
## **every** specialization $q_{12},q_{23},q_{13}\neq0$ exactly when $\det P$ is a unit of the Laurent ring $\mathbb Z[q_{12}^{\pm1},q_{23}^{\pm1},q_{13}^{\pm1}]$, i.e. $\pm$ a monomial.
## `SQG_IsLaurentUnit(f)` tests that.
#############################################################################

# --- [cell 138, code] ---
# f is a unit of the Laurent ring: numerator and denominator are monomials with coefficient 1 or -1.
SQG_IsLaurentUnit := function(f)
    local parts;
    if not IsRationalFunction(f) then
        return f in [ 1, -1 ];
    fi;
    parts := List([ NumeratorOfRationalFunction(f), DenominatorOfRationalFunction(f) ], ExtRepPolynomialRatFun);
    return ForAll(parts, e -> Length(e) = 2 and e[2] in [ 1, -1 ]);
end;;

#############################################################################
##  [cell 139, markdown]
##
## `SQG_IsLaurent(f)` tests that $f$ is a Laurent polynomial: its denominator is a monomial, so $f$ has no pole at nonzero values of the parameters.
#############################################################################

# --- [cell 140, code] ---
# Every entry has a monomial denominator: the entry is a Laurent polynomial (no pole at nonzero values of the parameters).
SQG_IsLaurent := function(f)
    if not IsRationalFunction(f) then
        return true;
    fi;
    return Length(ExtRepPolynomialRatFun(DenominatorOfRationalFunction(f))) = 2;
end;;

# --- [cell 141, code] ---
P    := CoordMat(A, pbw);;
detP := DeterminantMat(P);;
Print("det P = ", detP, "\n");
Verify("det P is a unit of the Laurent ring Z[q12^+-1, q23^+-1, q13^+-1]", SQG_IsLaurentUnit(detP));
Print("  => the 64 PBW elements are a basis of B(V) for all q12, q23, q13 <> 0.\n");

#############################################################################
##  [cell 142, markdown]
##
## ## 11. The algebra defined by the relations *is* $\mathcal B(V)$ (check with skew derivations)
##
## Let $I$ be the ideal generated by the eight relations, $Q=T(V)/I$ (the algebra of dimension 64 computed above) and $\mathcal J$ the Nichols ideal, so $\mathcal B(V)=T(V)/\mathcal J$.
## Two facts prove $I=\mathcal J$ (the notebook computes both):
##
## * **(a) $I\subseteq\mathcal J$.** $\mathcal J$ is characterized by: $x\in\mathcal J^m$ ($m\ge2$) iff $\partial_i(x)\in\mathcal J^{m-1}$ for every $i$. The relations are homogeneous
##   and $\partial_i(axb)=a\,\partial_i(x\,\cdot)+\partial_i(a)\,(g_i\cdot xb)$, so $\partial_i(I)\subseteq I$ as soon as $\partial_i(r)\in I$ for each *generator* $r$ of $I$; then induction on the degree gives $I\subseteq\mathcal J$.
##   In the computation: the normal form of $\partial_i(r)$ is $0$ for the eight relations and the three derivations.
## * **(b) $\mathcal J\subseteq I$.** The derivations descend to $Q$ by (a). In $Q$ the image $\mathcal J/I$ is a graded ideal stable under all $\partial_i$; if it were nonzero, an element $x\neq0$ of minimal positive degree in it would satisfy
##   $\partial_i(x)\in(\mathcal J/I)^{m-1}=0$ for all $i$. But the joint kernel of $\partial_1,\partial_2,\partial_3$ on $Q$ is $\Bbbk\cdot1$ (degree 0): the **stacked matrix** of the three derivations has rank $\dim Q-1=63$.
##
## `DerMat(A, i, basis, qm)` is the matrix of $\partial_i$ on $Q$ in the given basis (column convention); it uses `NormalCoords`, hence no prefix.
#############################################################################

#############################################################################
##  [cell 143, markdown]
##
## `DerMat(A, i, basis, qm)` is the matrix of the skew derivation $\partial_i$ on the quotient algebra in the given basis (column $j$ = coordinates of $\partial_i(\text{basis}[j])$).
#############################################################################

# --- [cell 144, code] ---
# Matrix of the skew derivation d_i on the quotient algebra, in the given basis (column j = coordinates of d_i(basis[j])).
DerMat := function(A, i, basis, qm)
    local Pinv;
    Pinv := CoordMat(A, basis)^-1;
    return SQG_CancelMat( TransposedMat( List(basis, e -> NormalCoords(A, SQG_SkewDer(i, e, qm)) * Pinv) ) );
end;;

# --- [cell 145, code] ---
# (a)  d_i(r) = 0 in the quotient, for every relation r and every i.
for k in [1..Length(rels)] do
    Verify(Concatenation("relation ", String(k), ", multidegree ", String(SQG_RelationDegree(rels[k], n)),
                         ": d_1(r), d_2(r), d_3(r) vanish in the quotient"),
           ForAll([1..n], i -> IsZero(NormalCoords(A, SQG_SkewDer(i, rels[k], qm)))));
od;

# --- [cell 146, code] ---
# (b)  the stacked matrix of the three derivations has rank dim - 1.
D := List([1..n], i -> DerMat(A, i, pbw, qm));;
Verify("d_i lowers the Z^3-degree by e_i (i = 1,2,3)",
       ForAll([1..n], i -> SQG_GradedOK(D[i], -IdentityMat(n)[i], degs)));
Print("  rank of the stacked derivations = ", RankMat(Concatenation(D)), "\n");
Verify("rank = dim - 1 = 63: the common kernel of the derivations is the constants",
       RankMat(Concatenation(D)) = A.dim - 1);
Print("  => the Nichols ideal is generated by the eight relations: B(V) = T(V)/I has dimension 64.\n");

#############################################################################
##  [cell 147, markdown]
##
## ## 12. Matrices of left multiplication by $x_1$, $x_2$, $x_3$ in the PBW basis
##
## `LeftMat(A, x, basis)` returns the matrix of $y\mapsto x\,y$ in the basis `basis`, with the column convention of §4: if $P$ is the change-of-basis matrix of `basis`, the coordinates of
## $x\,e_j$ in the normal monomials are `NormalCoords(A, x*e_j)`, and multiplying by $P^{-1}$ converts them to coordinates in `basis`.
#############################################################################

# --- [cell 148, code] ---
# Matrix of  y -> x*y  in the given basis (column j = coordinates of x * basis[j]).
LeftMat := function(A, x, basis)
    local P, Pinv;
    P := CoordMat(A, basis);
    if IsZero(DeterminantMat(P)) then
        Error("the given list is not a basis of the algebra");
    fi;
    Pinv := P^-1;
    return SQG_CancelMat( TransposedMat( List(basis, e -> NormalCoords(A, SQG_MulPoly(x, e)) * Pinv) ) );
end;;

# --- [cell 149, code] ---
L := List([1..n], i -> LeftMat(A, SQG_Gen(i), pbw));;

#############################################################################
##  [cell 150, markdown]
##
## `SQG_NumNonzero(M)` is the number of nonzero entries of a matrix.
#############################################################################

# --- [cell 151, code] ---
SQG_NumNonzero := M -> Number(Concatenation(M), z -> not IsZero(z));;

# --- [cell 152, code] ---
Print("  nonzero entries of L_x1, L_x2, L_x3 (each matrix is 64 x 64): ", List(L, SQG_NumNonzero), "\n");
Verify("every entry of L_x1, L_x2, L_x3 is a Laurent polynomial in q12, q23, q13 (no poles at nonzero values)",
       ForAll(L, M -> ForAll(Concatenation(M), SQG_IsLaurent)));

# --- [cell 153, code] ---
Print("\nNonzero entries of L_x3 (left multiplication by x3; all of them are equal to 1):\n");
SQG_ShowNonzero(L[3]);

# --- [cell 154, code] ---
# For L_x1 only the entries different from 1 are listed (there are 64 nonzero entries in total).
Print("\nEntries of L_x1 different from 0 and 1:\n");
SQG_ShowNonzero(List(L[1], row -> List(row, function(z) if IsOne(z) then return 0; fi; return z; end)));

#############################################################################
##  [cell 155, markdown]
##
## ### Checks (all identities hold in $\mathbb Q(q_{12},q_{23},q_{13})$, i.e. for every nonzero value of the parameters)
##
## * the operators of the root vectors are the polynomials $x_{12},x_{23},x_{123}$ evaluated on the $L_{x_i}$ (`SQG_EvalPoly`, i.e. their braided commutators) and agree with `LeftMat` of the root-vector polynomials;
## * the **eight defining relations hold for the matrices** (`SQG_EvalPoly` of each relation);
## * the matrices respect the $\mathbb Z^3$-grading: $L_{x_\beta}$ raises the degree by $\beta$;
## * the top element $x_3x_{23}x_2x_{123}x_{12}x_1$ acts as the matrix unit $E_{64,1}$;
## * **regular representation**: applying the root matrices to $e_1=1$ in the order of the PBW product gives back every basis vector $e_i$. Hence $x\mapsto L_x$ is faithful.
##   It is an algebra homomorphism because the multiplication is associative.
#############################################################################

# --- [cell 156, code] ---
# Matrices of the six root vectors (convex order): the root-vector polynomials evaluated on the three generators.
Lroot := List(roots, p -> SQG_EvalPoly(p, L));;
Verify("L_{x12}, L_{x23}, L_{x123} (braided commutators of the L_i) = LeftMat of the root-vector polynomials",
       ForAll([2,3,5], k -> IsZero(Lroot[k] - LeftMat(A, roots[k], pbw))));

# --- [cell 157, code] ---
# The eight defining relations, evaluated on the matrices.
relMats := List(rels, r -> SQG_EvalPoly(r, L));;
for k in [1..Length(relMats)] do
    Verify(Concatenation("relation ", String(k), " (multidegree ", String(SQG_RelationDegree(rels[k], n)), ") holds for the matrices"),
           IsZero(relMats[k]));
od;

# --- [cell 158, code] ---
# Grading.
for k in [1..6] do
    Verify(Concatenation("L_", rootNames[k], " has degree ", String(rdeg[k])), SQG_GradedOK(Lroot[k], rdeg[k], degs));
od;

# --- [cell 159, code] ---
# The top element (degree 10) acts as E_{64,1}.
Ltop := Product(Reversed(Lroot));;
E64  := NullMat(64, 64) * One(q12);;  E64[64][1] := One(q12);;
Verify("L_{x3 x23 x2 x123 x12 x1} = E_{64,1}", IsZero(Ltop - E64));

#############################################################################
##  [cell 160, markdown]
##
## `SQG_ApplyPBW(e, Lroot)` applies the PBW element with exponent vector $e$ to $e_1=1$ by means of the root matrices: the rightmost factor ($x_1$) acts first.
#############################################################################

# --- [cell 161, code] ---
# Regular representation: the PBW element with exponents e is obtained from e_1 = 1 by applying the root matrices,
# the rightmost factor (x1) first.
SQG_ApplyPBW := function(e, Lroot)
    local v, k, j;
    v := ListWithIdenticalEntries(Length(Lroot[1]), Zero(Lroot[1][1][1]));
    v[1] := One(Lroot[1][1][1]);
    for k in [1..Length(e)] do
        for j in [1..e[k]] do
            v := Lroot[k] * v;
        od;
    od;
    return v;
end;;

# --- [cell 162, code] ---
Verify("L_{e_i} e_1 = e_i for the 64 PBW elements (the regular representation is faithful)",
       ForAll([1..64], i -> IsZero(SQG_ApplyPBW(pbwExps[i], Lroot) - IdentityMat(64)[i] * One(q12))));

#############################################################################
##  [cell 163, markdown]
##
## ## 13. Plugging in values of the parameters
##
## When a numerical value is needed there are two equivalent ways; the cell below does both and checks that they agree.
##
## 1. **Specialize the generic matrices.** It is instantaneous.
## 2. **Recompute from scratch at the values.** It is slower, but it needs no theory about specialization: it is an independent check.
#############################################################################

#############################################################################
##  [cell 164, markdown]
##
## `SQG_SpecializeAt(M, indets, vals)` substitutes the values `vals` for the indeterminates `indets` in every entry of a matrix. A zero numerator gives `0`; if a denominator
## vanishes, GAP's unreduced multivariate fractions are first simplified with a gcd, and a true pole is reported as an error.
#############################################################################

# --- [cell 165, code] ---
# Substitute values for indeterminates in every entry of a matrix over a field of rational functions.
SQG_SpecializeAt := function(M, indets, vals)
    local f;
    f := function(x)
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
    end;
    return List(M, row -> List(row, f));
end;;

#############################################################################
##  [cell 166, markdown]
##
## `RunPipeline(qv, exps)` runs relations → Gröbner basis → PBW matrices over $\mathbb Q$ with the numerical braiding matrix `qv`.
#############################################################################

# --- [cell 167, code] ---
# The whole computation (relations, Groebner basis, PBW matrices of the generators) for a numerical braiding matrix qv.
RunPipeline := function(qv, exps)
    local nn, rl, G, Aq, rt, bas;
    nn  := Length(qv);
    rl  := SQG_RelsOf(qv);
    # Quotient data, built inline (same three GBNP calls as in section 9).
    G   := SGrobner(rl);
    Aq  := rec( GB := G, B := List(BaseQA(G, nn, 0), p -> p[1][1]), dim := DimQA(G, nn), one := One(qv[1][1]) );
    rt  := SQG_RootVectors(qv);
    bas := List(exps, e -> SQG_PBWElement(e, rt));
    return rec( A := Aq, pbw := bas, L := List([1..nn], i -> LeftMat(Aq, SQG_Gen(i), bas)) );
end;;

# --- [cell 168, code] ---
# Cross-check: specialization of the generic matrices = computation from scratch, for several values of (q12, q23, q13).
indetsQ := [ q12, q23, q13 ];;
for vals in [ [2,3,5], [1,1,1], [-1,2,1/3], [7/5,-3,2] ] do
    qv := SQG_BraidingFromDiagram(vertexLabels, edgeLabels, [ [0, vals[1], vals[3]], [0, 0, vals[2]], [0, 0, 0] ]);
    R  := RunPipeline(qv, pbwExps);
    specL := List(L, M -> SQG_SpecializeAt(M, indetsQ, vals));
    ok := R.A.dim = 64 and specL = R.L;
    Print("  (q12,q23,q13) = ", vals, ":  dim = ", R.A.dim, ",  specialization = recomputation: ", ok, "\n");
    if not ok then
        Error("cross-check failed for the values ", vals);
    fi;
od;

#############################################################################
##  [cell 169, markdown]
##
## ## 14. The Verma module: $y_i$, $K_i$
#############################################################################

#############################################################################
##  [cell 170, markdown]
##
## The Verma module of weight $\beta$ is $\mathsf V(\beta)=\mathcal B(V)\otimes\Bbbk_\beta$, with basis $e_j\otimes v$ ($e_j$ the PBW basis, $v=1\otimes1$ the top vector).
##
## * $x_i$ acts by left multiplication: the matrices $L_{x_i}$ of §12 (they do not depend on $\beta$).
## * $K_i$ acts on $e\otimes v$ of $\mathbb Z^3$-degree $d$ by the scalar $\kappa_i\prod_j(q_{ij}q_{ji})^{d_j}$, where $\kappa_i$ is the scalar by which $K_i$ acts on $v$.
##   With $q_{12}q_{21}=q_{23}q_{32}=-1$ and $q_{13}q_{31}=1$: $K_1=\kappa_1\mathrm{diag}\big((-1)^{d_2}\big)$, $K_2=\kappa_2\mathrm{diag}\big((-1)^{d_1+d_3}\big)$, $K_3=\kappa_3\mathrm{diag}\big((-1)^{d_2}\big)$.
## * $y_i$ is determined by $y_iv=0$ and the cross relations $\;y_ix_j=q_{ji}\,x_jy_i+\delta_{i,j}(1-K_i)\;$, $\;K_ix_j=q_{ij}q_{ji}\,x_jK_i$. Unwinding them on a word $a_1\cdots a_m$:
## $$y_i(a_1\cdots a_m\,v)=\sum_{k:\ a_k=i}\Big(\prod_{l<k}q_{a_l,i}\Big)\Big(1-\kappa_i\prod_{l>k}q_{i,a_l}q_{a_l,i}\Big)\;a_1\cdots\widehat{a_k}\cdots a_m\,v .$$
##
## $\kappa_1,\kappa_2,\kappa_3$ are three **more indeterminates**: the field of coefficients is now $\mathbb Q(q_{12},q_{23},q_{13},\kappa_1,\kappa_2,\kappa_3)$, so one computation covers every weight.
#############################################################################

#############################################################################
##  [cell 171, markdown]
##
## **Module and PBW basis:**
## $
## \mathsf V(\beta)=\mathcal B(V)\otimes\Bbbk_\beta,
## \,
## \mathcal B(V)=\bigoplus_{\mathbf d\in\mathbb Z^3}\mathcal B(V)_{\mathbf d}.
## $ Let $v=1\otimes1$ be the top vector.
##
## **Generator actions:**
##
## - **Positive generators:** $x_i$ act by left multiplication ($L_{x_i}$).
## - **Cartan generators:** on degree $\mathbf d=(d_1,d_2,d_3)$,
##   $$
##   \begin{aligned}
##   K_1&=\kappa_1\operatorname{diag}((-1)^{d_2}),&
##   K_2&=\kappa_2\operatorname{diag}((-1)^{d_1+d_3}),&
##   K_3&=\kappa_3\operatorname{diag}((-1)^{d_2}).
##   \end{aligned}
##   $$
## - **Negative generators:** \(y_i v=0\), determined by
##   $
##   y_ix_j=q_{ji}x_jy_i+\delta_{ij}(1-K_i).
##   $
##
## **Generic weight:**
## $
## \Bbbk=\mathbb Q(q_{12},q_{23},q_{13},
## \kappa_1,\kappa_2,\kappa_3).
## $
##
## *The parameters $\kappa_1,\kappa_2,\kappa_3$ allow a single computation for arbitrary highest weight.*
#############################################################################

# --- [cell 172, code] ---
# kappa_i = scalar by which K_i acts on the top vector v: three more indeterminates.
k1 := Indeterminate(Rationals, "kappa1");;
k2 := Indeterminate(Rationals, "kappa2");;
k3 := Indeterminate(Rationals, "kappa3");;
kappa := [ k1, k2, k3 ];;

#############################################################################
##  [cell 173, markdown]
##
## `SQG_YAction(i, p, qm, kappa)` applies the formula above to a polynomial $p$: it is the action of $y_i$ on $p\,v$.
#############################################################################

# --- [cell 174, code] ---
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

#############################################################################
##  [cell 175, markdown]
##
## `YMat(A, i, basis, qm, kappa)` is the matrix of $y_i$ on $\mathsf V(\beta)$ in the given basis (column convention of §4).
#############################################################################

# --- [cell 176, code] ---
# Matrix of y_i on V(beta) in the given basis of B(V).
YMat := function(A, i, basis, qm, kappa)
    local Pinv;
    Pinv := CoordMat(A, basis)^-1;
    return SQG_CancelMat( TransposedMat( List(basis, e -> NormalCoords(A, SQG_YAction(i, e, qm, kappa)) * Pinv) ) );
end;;

#############################################################################
##  [cell 177, markdown]
##
## `SQG_KMatrices(qm, kappa, degs)` gives the diagonal matrices $K_i$: the entry of a basis vector of degree $d$ is $\kappa_i\prod_j(q_{ij}q_{ji})^{d_j}$.
#############################################################################

# --- [cell 178, code] ---
# K_i: diagonal matrices, kappa_i * prod_j (q_ij q_ji)^(d_j) on the basis vector of degree d.
SQG_KMatrices := function(qm, kappa, degs)
    return List([1..Length(qm)], i -> DiagonalMat(List(degs, d ->
               kappa[i] * Product([1..Length(qm)], j -> (qm[i][j] * qm[j][i])^d[j]))));
end;;

# --- [cell 179, code] ---
Y    := List([1..n], i -> YMat(A, i, pbw, qm, kappa));;
Kmat := SQG_KMatrices(qm, kappa, degs);;

# --- [cell 180, code] ---
Print("  nonzero entries of Y_1, Y_2, Y_3: ", List(Y, SQG_NumNonzero), "\n");
Verify("K_1 = kappa1 diag((-1)^d2),  K_2 = kappa2 diag((-1)^(d1+d3)),  K_3 = kappa3 diag((-1)^d2)",
       IsZero(Kmat[1] - k1 * DiagonalMat(List(degs, d -> (-1)^d[2])))
       and IsZero(Kmat[2] - k2 * DiagonalMat(List(degs, d -> (-1)^(d[1] + d[3]))))
       and IsZero(Kmat[3] - k3 * DiagonalMat(List(degs, d -> (-1)^d[2]))));

#############################################################################
##  [cell 181, markdown]
##
## ### Checks: the module structure
##
## * $y_iv=0$: the first column of each $Y_i$ is zero;
## * $y_i$ is **well defined** on $\mathcal B(V)$: it sends every element of the Gröbner basis (the relations) to $0$ modulo the ideal;
## * the cross relations hold **as matrices**: $Y_iL_{x_j}-q_{ji}L_{x_j}Y_i=\delta_{i,j}(1-K_i)$ and $K_iL_{x_j}=q_{ij}q_{ji}L_{x_j}K_i$. (Together with $y_iv=0$ they determine the action on all of $\mathsf V(\beta)$.)
## * $Y_i$ lowers the $\mathbb Z^3$-degree by $\varepsilon_i$, and $Y_i^2=0$.
#############################################################################

# --- [cell 182, code] ---
Verify("y_i v = 0 (the first column of Y_i is zero)", ForAll(Y, M -> ForAll(M, row -> IsZero(row[1]))));
Verify("y_i is well defined: it maps the relations (Groebner basis) to 0",
       ForAll(A.GB, g -> ForAll([1..n], i -> IsZero(NormalCoords(A, SQG_YAction(i, g, qm, kappa))))));

#############################################################################
##  [cell 183, markdown]
##
## `Kd(i, j)` is the Kronecker delta $\delta_{i,j}$.
#############################################################################

# --- [cell 184, code] ---
# Kronecker delta, and the identity matrix.
Kd  := function(i, j)
           if i = j then
               return 1;
           fi;
           return 0;
       end;;

# --- [cell 185, code] ---
IdN := IdentityMat(64) * One(q12);;

# --- [cell 186, code] ---
for i in [1..n] do
    for j in [1..n] do
        Verify(Concatenation("y", String(i), " x", String(j), " - q", String(j), String(i),
                             " x", String(j), " y", String(i), " = delta (1 - K", String(i), ")"),
               IsZero(Y[i] * L[j] - qm[j][i] * L[j] * Y[i] - Kd(i, j) * (IdN - Kmat[i])));
    od;
od;

# --- [cell 187, code] ---
Verify("K_i x_j = q_ij q_ji x_j K_i  for all i, j",
       ForAll(Cartesian([1..n], [1..n]), ij -> IsZero(Kmat[ij[1]] * L[ij[2]] - qm[ij[1]][ij[2]] * qm[ij[2]][ij[1]] * L[ij[2]] * Kmat[ij[1]])));

# --- [cell 188, code] ---
for i in [1..n] do
    Verify(Concatenation("Y", String(i), " has degree -e", String(i), " and Y", String(i), "^2 = 0"),
           SQG_GradedOK(Y[i], -IdentityMat(n)[i], degs) and IsZero(Y[i]^2));
od;

#############################################################################
##  [cell 189, markdown]
##
## ## 15. The top vector: $y_{\mathrm{top}}x_{\mathrm{top}}$ and the scalar $c(\beta)$
##
## With $x_{\mathrm{top}}=x_3x_{23}x_2x_{123}x_{12}x_1$ (the element of degree 10, §12) and $y_{\mathrm{top}}=y_3y_{23}y_2y_{123}y_{12}y_1$, the root vectors $y_\beta$ built from $y_1,y_2,y_3$ with the **same** braided commutators,
## $$y_{\mathrm{top}}\,x_{\mathrm{top}}\,v=c(\beta)\,v,\qquad c(\beta)\in\mathbb Q(q_{12},q_{23},q_{13},\kappa_1,\kappa_2,\kappa_3).$$
## In matrix terms $Y_{\mathrm{top}}X_{\mathrm{top}}=c\,E_{1,1}$, because $X_{\mathrm{top}}=E_{64,1}$ and $Y_{\mathrm{top}}$ sends $e_{64}$ to $c\,e_1$ and everything else to $0$.
## Since $\mathcal B(V)$ is a Frobenius algebra, the Verma module is simple **iff $c(\beta)\ne0$** (as in rank 2; §16 confirms it on 64 weights).
#############################################################################

# --- [cell 190, code] ---
# The y-root vectors: the same braided commutators as for the x's (the root-vector polynomials evaluated on the matrices Y_i).
Yroot := List(roots, p -> SQG_EvalPoly(p, Y));;
rootNamesY := [ "Y1", "Y12", "Y123", "Y2", "Y23", "Y3" ];;
for k in [1..6] do
    Verify(Concatenation(rootNamesY[k], "^2 = 0"), IsZero(Yroot[k]^2));
od;

# --- [cell 191, code] ---
Ytop := Product(Reversed(Yroot));;
Verify("the only nonzero entry of Y_top is (1,64)",
       Filtered(Cartesian([1..64], [1..64]), ij -> not IsZero(Ytop[ij[1]][ij[2]])) = [ [1,64] ]);

# --- [cell 192, code] ---
Xtop := Ltop;;                          # = E_{64,1}
cc   := SQG_Cancel(Ytop[1][64]);;       # the scalar c(beta):  Y_top X_top = c E_{1,1}
E11  := NullMat(64, 64) * One(q12);;  E11[1][1] := One(q12);;
Verify("Y_top X_top = c * E_{1,1}", IsZero(Ytop * Xtop - cc * E11));

#############################################################################
##  [cell 193, markdown]
##
## ### The closed form of $c(\beta)$
##
## GAP factors the numerator and the denominator is the monomial $q_{12}^6q_{23}^4q_{13}^7$; the result is
## $$c(\beta)=-16\,q_{12}^{-6}\,q_{23}^{-4}\,q_{13}^{-7}\;(1-\kappa_1)(1-\kappa_2)(1-\kappa_3)(1+\kappa_1\kappa_2)(1+\kappa_2\kappa_3)(1-\kappa_1\kappa_2\kappa_3).$$
## There is **one factor for each positive root** $\beta=\sum_ib_i\alpha_i$. In all six cases (and in rank 2, §17) the factor is $1-\kappa^{\beta}\prod_{i<j}(q_{ij}q_{ji})^{b_ib_j}$ with $\kappa^\beta=\prod_i\kappa_i^{b_i}$;
## `SQG_RootFactor(qm, kappa, b)` computes it. (That this is the general pattern is an *observation* from the examples computed here, not a theorem proved in the notebook.)
## The constant $-16\,q_{12}^{-6}q_{23}^{-4}q_{13}^{-7}$ is a unit of the Laurent ring times $-16$, so $c(\beta)\neq0$ exactly when no factor vanishes (in characteristic $\ne2$).
#############################################################################

# --- [cell 194, code] ---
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

# --- [cell 195, code] ---
R6 := PolynomialRing(Rationals, [ q12, q23, q13, k1, k2, k3 ]);;
Print("Denominator of c: ", DenominatorOfRationalFunction(cc), "\n");
Print("Numerator of c factors as: ", Factors(R6, NumeratorOfRationalFunction(cc)), "\n");

cformula := -16 * q12^-6 * q23^-4 * q13^-7 * (1-k1) * (1-k2) * (1-k3) * (1+k1*k2) * (1+k2*k3) * (1-k1*k2*k3);;
Verify("c = -16 q12^-6 q23^-4 q13^-7 (1-k1)(1-k2)(1-k3)(1+k1k2)(1+k2k3)(1-k1k2k3)", IsZero(cc - cformula));
Verify("c = -16 q12^-6 q23^-4 q13^-7 * prod over the six roots of SQG_RootFactor",
       IsZero(cc + 16 * q12^-6 * q23^-4 * q13^-7 * Product(List(rdeg, b -> SQG_RootFactor(qm, kappa, b)))));

#############################################################################
##  [cell 196, markdown]
##
## ## 16. The simple quotient $\mathsf L(\beta)$ and the weights where $c(\beta)$ vanishes
##
## When $c(\beta)=0$ the Verma module is not simple. The simple quotient $\mathsf L(\beta)$ is computed degree by degree from the matrices $Y_i$ at numerical values:
## let $T_0=(1)$ and, for the multidegree $d$, let $T_d$ be a basis of the row space of the stacked matrices $T_{d-\varepsilon_i}\cdot Y_i[\text{degree }d-\varepsilon_i,\ \text{degree }d]$.
## Then $\dim\mathsf L(\beta)_d=\mathrm{rank}\,T_d$ (these rows are the functionals $w\mapsto(Y_{u_1}\cdots Y_{u_k}w)_{\text{component on }v}$, i.e. the Shapovalov form in degree $d$).
#############################################################################

#############################################################################
##  [cell 197, markdown]
##
## `SQG_SimpleQuotient(Yn, degs)` returns the multidegrees and the dimensions $\dim\mathsf L(\beta)_d$ of the simple quotient, from the numerical matrices `Yn` and the degrees `degs` of the basis vectors.
#############################################################################

# --- [cell 198, code] ---
# Dimensions of the simple quotient by multidegree: Yn = numerical matrices Y_i, degs = degrees of the basis vectors.
SQG_SimpleQuotient := function(Yn, degs)
    local nn, ds, T, dimL, d, J, R, i, e, pe, Je, Rb;
    nn := Length(Yn);
    ds := Set(degs);
    SortBy(ds, d -> [ Sum(d), d ]);
    T := [];  
    dimL := [];
    for d in ds do
        J := Filtered([1..Length(degs)], j -> degs[j] = d);
        if Sum(d) = 0 then
            Rb := [ [ 1 ] ];
        else
            R := [];
            for i in [1..nn] do
                e := ShallowCopy(d);  e[i] := e[i] - 1;
                pe := Position(ds, e);
                if pe <> fail and Length(T[pe]) > 0 then
                    Je := Filtered([1..Length(degs)], j -> degs[j] = e);
                    Append(R, T[pe] * Yn[i]{Je}{J});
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
    od;
    return rec( degrees := ds, dims := dimL );
end;;

#############################################################################
##  [cell 199, markdown]
##
## `SQG_HilbertByHeight(S)` adds the dimensions up by total degree: the Hilbert series of $\mathsf L(\beta)$.
#############################################################################

# --- [cell 200, code] ---
# Hilbert series of the simple quotient, by total degree.
SQG_HilbertByHeight := function(S)
    local h, k;
    h := ListWithIdenticalEntries(Maximum(List(S.degrees, Sum)) + 1, 0);
    for k in [1..Length(S.degrees)] do
        h[Sum(S.degrees[k]) + 1] := h[Sum(S.degrees[k]) + 1] + S.dims[k];
    od;
    return h;
end;;

#############################################################################
##  [cell 201, markdown]
##
## `SQG_FirstDrop(S, degs)` is the first multidegree where $\dim\mathsf L(\beta)_d$ is smaller than $\dim\mathsf V(\beta)_d$ (the degree of the first singular vector), or `fail` if there is none.
#############################################################################

# --- [cell 202, code] ---
# The first multidegree (in the order of S.degrees) where L(beta) is smaller than the Verma module (fail if none).
SQG_FirstDrop := function(S, degs)
    local k;
    k := First([1..Length(S.degrees)], t -> S.dims[t] < Number(degs, d -> d = S.degrees[t]));
    if k = fail then
        return fail;
    fi;
    return S.degrees[k];
end;;

#############################################################################
##  [cell 203, markdown]
##
## `Ysp(kv)` gives the matrices $Y_i$ at the numerical values $q=(2,3,5)$ and the weight $\kappa=$ `kv`, and `cAt(kv)` gives the value of $c(\beta)$ there (the specialization is done once per weight).
#############################################################################

# --- [cell 204, code] ---
# Numerical values: (q12, q23, q13) = (2, 3, 5) and kappa given.  Y_i are specialized once per weight.
indets := [ q12, q23, q13, k1, k2, k3 ];;
qvals  := [ 2, 3, 5 ];;
Ysp    := kv -> List(Y, M -> SQG_SpecializeAt(M, indets, Concatenation(qvals, kv)));;
cAt    := kv -> SQG_SpecializeAt([[cc]], indets, Concatenation(qvals, kv))[1][1];;

#############################################################################
##  [cell 205, markdown]
##
## **A generic weight.** For $\kappa=(2,3,5)$ no factor vanishes, so $\mathsf L(\beta)=\mathsf V(\beta)$ has the Hilbert series of $\mathcal B(V)$.
#############################################################################

# --- [cell 206, code] ---
S  := SQG_SimpleQuotient(Ysp([2,3,5]), degs);;
hL := SQG_HilbertByHeight(S);;
Print("  kappa = [2,3,5]:  c = ", cAt([2,3,5]), ",  Hilbert series of L = ", hL, ",  dim = ", Sum(hL), "\n");
Verify("generic weight: L(beta) = V(beta), dimension 64", hL = [1,3,5,8,10,10,10,8,5,3,1]);

#############################################################################
##  [cell 207, markdown]
##
## `SQG_Indicator(condition)` is $1$ if the condition holds and $0$ otherwise; it is used to write the pattern of vanishing factors of $c$.
#############################################################################

# --- [cell 208, code] ---
# 1 if the condition holds, 0 otherwise.
SQG_Indicator := function(condition)
    if condition then
        return 1;
    fi;
    return 0;
end;;

#############################################################################
##  [cell 209, markdown]
##
## `bits(kv)` is the 0/1 pattern of vanishing factors of $c$ for the weight $\kappa=$ `kv`: one entry for each positive root, in the convex order.
#############################################################################

# --- [cell 210, code] ---
# The pattern of vanishing factors of c: a 0/1 vector with one entry per positive root (numerical kappa, braiding qmNum).
bits := kv -> List(rdeg, b -> SQG_Indicator(IsZero(SQG_RootFactor(qmNum, kv, b))));;

#############################################################################
##  [cell 211, markdown]
##
## **One vanishing factor.** One weight for each positive root, chosen so that exactly the factor of that root vanishes. In each case $c(\beta)=0$, the simple quotient has dimension $32$ (half of $64$),
## and the **first multidegree where $\mathsf L(\beta)$ is smaller than $\mathsf V(\beta)$ is exactly the root**: the singular vector sits in the degree of the root whose factor vanishes.
#############################################################################

# --- [cell 212, code] ---
# One weight per root (convex order); only the factor of that root vanishes.
kappaOfRoot := [ [1, 2, 3],          # alpha1:              1 - kappa1 = 0
                 [2, -1/2, 3],       # alpha1+alpha2:       1 + kappa1 kappa2 = 0
                 [2, 3, 1/6],        # alpha1+alpha2+alpha3: 1 - kappa1 kappa2 kappa3 = 0
                 [2, 1, 3],          # alpha2:              1 - kappa2 = 0
                 [3, 2, -1/2],       # alpha2+alpha3:       1 + kappa2 kappa3 = 0
                 [2, 3, 1] ];;       # alpha3:              1 - kappa3 = 0

# --- [cell 213, code] ---
rootRows := [];;
for k in [1..6] do
    kv := kappaOfRoot[k];
    S  := SQG_SimpleQuotient(Ysp(kv), degs);
    hL := SQG_HilbertByHeight(S);
    Add(rootRows, [ rdeg[k], kv, cAt(kv), hL, Sum(hL) ]);
    Verify(Concatenation("root ", String(rdeg[k]), ": only its factor vanishes, dim L = 32, first drop at ", String(rdeg[k])),
           bits(kv) = IdentityMat(6)[k]
           and IsZero(cAt(kv)) and Sum(hL) = 32 and SQG_FirstDrop(S, degs) = rdeg[k]);
od;

# --- [cell 214, code] ---
SQG_Table(rec(
    columns := [ "root", "kappa", "c", "Hilbert series of L", "dim" ],
    rows    := rootRows ));

#############################################################################
##  [cell 215, markdown]
##
## **A grid of weights.** All $\kappa\in\{1,-1,2,-\tfrac12\}^3$ (64 weights, $q=(2,3,5)$). For each weight the cell computes $c(\beta)$, the dimension of $\mathsf L(\beta)$ and the *pattern* of vanishing factors
## (a $0/1$ vector, one entry per root in the order of §3). It checks that $\dim\mathsf L(\beta)=64$ **iff** $c(\beta)\ne0$, that $c(\beta)=0$ iff some factor vanishes, and that the dimension depends only on the pattern
## (on this grid); then the table of patterns that occur is printed.
#############################################################################

# --- [cell 216, code] ---
grid := [ 1, -1, 2, -1/2 ];;
table := [];;
agree := true;;
for kv in Tuples(grid, n) do
    S  := SQG_SimpleQuotient(Ysp(kv), degs);
    dL := Sum(S.dims);
    bt := bits(kv);
    cz := IsZero(cAt(kv));
    if (dL = 64) <> (not cz) or (Sum(bt) = 0) <> (not cz) then
        agree := false;
    fi;
    Add(table, [ bt, dL, kv ]);
od;

# --- [cell 217, code] ---
Print("  weights computed: ", Length(table), "\n");
Verify("on the 64 weights:  dim L = 64  <=>  c <> 0  <=>  no factor vanishes", agree);
Verify("on the grid, dim L depends only on the pattern of vanishing factors",
       Length(Set(List(table, r -> [ r[1], r[2] ]))) = Length(Set(List(table, r -> r[1]))));

# --- [cell 218, code] ---
# One line per pattern: vanishing factors (roots in the order a1, a1+a2, a1+a2+a3, a2, a2+a3, a3), dim L, one example.
firstOf  := pt -> First(table, t -> t[1] = pt);;
patterns := Set(List(table, r -> r[1]));;
SortBy(patterns, pt -> [ Sum(pt), -firstOf(pt)[2], pt ]);

# --- [cell 219, code] ---
SQG_Table(rec(
    columns := [ "pattern", "dim L", "example kappa" ],
    rows    := List(patterns, pt -> [ JoinStringsWithSeparator(List(pt, String), ""), firstOf(pt)[2], firstOf(pt)[3] ]) ));

#############################################################################
##  [cell 220, markdown]
##
## Reading the table (the weights are a sample of the weight space, not a classification):
##
## * The first row is the generic situation, $c(\beta)\neq0$: $\mathsf L(\beta)=\mathsf V(\beta)$ and the dimension is $64$.
## * The six rows with a single $1$ are the six roots: **one vanishing factor gives $\dim\mathsf L(\beta)=32$**, half of the Verma module, and (see above) the singular vector sits in the multidegree of that root.
## * When several factors vanish at the same time the simple module is smaller ($24,\ 20,\ 16,\ 14,\ 8,\ 6,\ 4$), down to the **trivial module** of dimension $1$ (all the $x_i$ act by $0$) at $\kappa=(1,1,1)$.
## * The Hilbert series of $\mathsf L(\beta)$ for each weight can be obtained with `SQG_HilbertByHeight(SQG_SimpleQuotient(Ysp(kv), degs))`.
#############################################################################

#############################################################################
##  [cell 221, markdown]
##
## ## 17. Cross-check: rank 2 with the same functions
##
## Nothing above is specific to rank 3 except the data of §8 (root multidegrees, heights, the two functions `SQG_RootVectors`/`SQG_RelsOf`) and the diagram of §7.
## As a test of the generality of the code, the **rank-2 algebra of dimension 8** is recomputed here with the very same functions (`SQG_BraidingFromDiagram`, `SQG_AdC`, `SQG_EvalPoly`, `SQG_PBWExponents`, `SQG_PBWElement`,
## `NormalCoords`, `LeftMat`, `DerMat`, `YMat`, `SQG_RootFactor`, ...), only with the data of type $A_2$ at $q=-1$: roots $\alpha_1<\alpha_1+\alpha_2<\alpha_2$, relations $x_1^2=x_{12}^2=x_2^2=0$.
## The results must agree with the rank-2 notebook: $\dim=8$, Hilbert series $[1,2,2,2,1]$, and $c(\beta)=-2q_{12}^{-2}(1-\kappa_1)(1-\kappa_2)(1+\kappa_1\kappa_2)$.
#############################################################################

# --- [cell 222, code] ---
# Type A2 at q = -1: braiding, root vectors (convex order x1 < x12 < x2) and the three relations x_beta^2 = 0.
qm2      := SQG_BraidingFromDiagram([ -1, -1 ], [ [0, -1], [0, 0] ], [ [0, q12], [0, 0] ]);;
gens2    := List([1..2], SQG_Gen);;
rdeg2    := [ [1,0], [1,1], [0,1] ];;
heights2 := [ 2, 2, 2 ];;
roots2   := [ gens2[1], SQG_AdC(qm2, gens2[1], [1,0], gens2[2], [0,1]), gens2[2] ];;
rels2    := List(roots2, r -> SQG_MulPoly(r, r));;

# --- [cell 223, code] ---
GB2 := SGrobner(rels2);;
A2  := rec( GB := GB2, B := List(BaseQA(GB2, 2, 0), p -> p[1][1]), dim := DimQA(GB2, 2), one := One(q12) );;

# --- [cell 224, code] ---
exps2 := SQG_PBWExponents(heights2, rdeg2);;
degs2 := List(exps2, e -> SQG_PBWDegree(e, rdeg2));;
pbw2  := List(exps2, e -> SQG_PBWElement(e, roots2));;

# --- [cell 225, code] ---
Verify("rank 2: dim = 8", A2.dim = 8);
Verify("rank 2: Hilbert series [1,2,2,2,1] = prod (1 + t^|beta|)",
       SQG_PBWHilbert(List(rdeg2, Sum), heights2) = [1,2,2,2,1]);
Verify("rank 2: det P is a unit of the Laurent ring", SQG_IsLaurentUnit(DeterminantMat(CoordMat(A2, pbw2))));
Verify("rank 2: the stacked derivations have rank dim - 1 = 7 (the relations define B(V))",
       RankMat(Concatenation(List([1,2], i -> DerMat(A2, i, pbw2, qm2)))) = 7);

# --- [cell 226, code] ---
# Left multiplication, Verma module and the scalar c in rank 2.
L2m    := List([1,2], i -> LeftMat(A2, gens2[i], pbw2));;
Y2m    := List([1,2], i -> YMat(A2, i, pbw2, qm2, [ k1, k2 ]));;
Yroot2 := List(roots2, r -> SQG_EvalPoly(r, Y2m));;
Ytop2  := Product(Reversed(Yroot2));;
c2     := SQG_Cancel(Ytop2[1][8]);;

# --- [cell 227, code] ---
Verify("rank 2: the Y-root vectors square to zero", ForAll(Yroot2, M -> IsZero(M^2)));
Verify("rank 2: c = -2 q12^-2 (1-kappa1)(1-kappa2)(1+kappa1 kappa2)  (as in the rank-2 notebook)",
       IsZero(c2 + 2 * q12^-2 * (1 - k1) * (1 - k2) * (1 + k1*k2)));
Verify("rank 2: c = -2 q12^-2 * product over the three roots of SQG_RootFactor",
       IsZero(c2 + 2 * q12^-2 * Product(List(rdeg2, b -> SQG_RootFactor(qm2, [ k1, k2 ], b)))));

#############################################################################
##  [cell 228, markdown]
##
## **A table of weights in rank 2.** For ten values of $(\kappa_1,\kappa_2)$ and $q_{12}=2$, the table gives the scalar $c(\beta)$, the Hilbert series of the simple quotient $\mathsf L(\beta)$ and its dimension. The simple quotient has dimension $8$ (the Verma module) exactly when $c(\beta)\neq0$.
#############################################################################

# --- [cell 229, code] ---
# Rank 2, q12 = 2: for each weight (kappa1, kappa2), the scalar c, the Hilbert series of L(beta) and its dimension.
indets2 := [ q12, k1, k2 ];;
rows2   := [];;
for kk in [ [2,3], [-1,-1], [-1,3], [1,3], [2,1], [2,-1/2], [3,-1/3], [1,-1], [-1,1], [1,1] ] do
    vals := Concatenation([ 2 ], kk);
    S2   := SQG_SimpleQuotient(List(Y2m, M -> SQG_SpecializeAt(M, indets2, vals)), degs2);
    h2   := SQG_HilbertByHeight(S2);
    Add(rows2, [ kk[1], kk[2], SQG_SpecializeAt([[c2]], indets2, vals)[1][1], h2, Sum(h2) ]);
od;
SQG_Table(rec(
    columns := [ "kappa1", "kappa2", "c", "Hilbert series of L", "dim" ],
    rows    := rows2 ));

# --- [cell 230, code] ---
Verify("rank 2: the dimensions of L are 8, 8, 8, 4, 4, 4, 4, 3, 3, 1 for the ten weights",
       List(rows2, r -> r[5]) = [ 8, 8, 8, 4, 4, 4, 4, 3, 3, 1 ]);
Verify("rank 2: dim L = 8 exactly when c <> 0, and c = -2 q12^-2 (1-kappa1)(1-kappa2)(1+kappa1 kappa2) in every row",
       ForAll(rows2, r -> (r[5] = 8) = (not IsZero(r[3])) and r[3] = -2 * 2^-2 * (1 - r[1]) * (1 - r[2]) * (1 + r[1] * r[2])));

#############################################################################
##  [cell 231, markdown]
##
## ## 18. Adapting the notebook to another Nichols algebra of diagonal type
##
## To compute the same objects for another finite-dimensional Nichols algebra of diagonal type with $n$ generators:
##
## 1. **Diagram (§7).** Give the vertex labels `vertexLabels`, the edge labels `edgeLabels` and the chosen entries `upperEntries` (indeterminates or numbers), and build `qm` with `SQG_BraidingFromDiagram`.
## 2. **Root data (§8).** Give the list `rdeg` of the multidegrees of the positive roots in a convex order, their `heights` (here all $2$), the function `SQG_RootVectors` (the braided commutators that define the root vectors, as polynomials)
##    and `SQG_RelsOf` (the defining relations, from Heckenberger's tables or from the literature). Rank 3 needed one relation that is *not* a power of a root vector or a Serre relation (§9 shows how to detect that).
## 3. **Quotient (§9).** Build the record `A` inline with `SGrobner`, `BaseQA`, `DimQA`; the dimension must be finite. Check the dimension and the Hilbert series against `SQG_PBWHilbert`.
## 4. **PBW basis (§10).** `SQG_PBWExponents`, `SQG_PBWElement`; check that $\det P$ is a Laurent unit.
## 5. **Nichols ideal (§11).** `DerMat` for each generator: the relations are annihilated (a) and the stacked rank is $\dim-1$ (b).
## 6. **Matrices (§12–13), Verma module (§14), $c(\beta)$ (§15), simple quotient (§16).** Unchanged. Only the closed form of $c(\beta)$ has to be re-derived (the pattern of `SQG_RootFactor` is a guide, not a proof).
##
## Cases that need a coefficient field other than $\mathbb Q(q_{12},q_{23},q_{13})$ (roots of unity: `CF(n)`, or finite fields) also run through the same functions as long as the coefficients support `*` and `^-1`.
## The functions that use GBNP are kept without the prefix; the functions with prefix `SQG_` never call GBNP and are the candidates for a small package.
##
## ### Quick reference
##
## | function | purpose | in the rank-2 notebook |
## |---|---|---|
## | `SQG_MulPoly(p, r)`, `SQG_AddPoly(p, r, c)`, `SQG_Gen(i)`, `SQG_Product(list)` | product, combination, generators and products of GBNP polynomials | `SQG_MulPoly` (the others are new) |
## | `SQG_BraidingFromDiagram(d, edge, upper)`, `SQG_Chi(qm, a, b)` | braiding matrix from the diagram; the bicharacter $\chi$ | new (hard-coded for two generators) |
## | `SQG_AdC(qm, x, a, y, b)`, `SQG_EvalPoly(p, M)` | braided commutator of polynomials; a polynomial evaluated on matrices | new |
## | `SQG_RootVectors(qm)`, `SQG_RelsOf(qm)` | **type-specific:** root vectors and defining relations (polynomials) | `SQG_RelsOf(q)`, `SQG_PBWBasis(q)` |
## | `SQG_PBWExponents`, `SQG_PBWDegree`, `SQG_PBWElement`, `SQG_PBWName`, `SQG_PBWHilbert` | PBW basis, its degrees, names and Hilbert series | `SQG_PBWBasis(q)` only |
## | `SQG_SkewDer(i, p, qm)`, `SQG_MultiDegree`, `SQG_RelationDegree` | skew derivations and degrees | `SQG_SkewDer` |
## | `SQG_IsLaurentUnit(f)`, `SQG_IsLaurent(f)` | units / Laurent polynomials | new |
## | `SQG_Cancel(f)`, `SQG_CancelMat(M)` | rational functions in lowest terms (gcd cancellation) | new |
## | `SQG_ShowNonzero(M)`, `SQG_NumNonzero(M)`, `SQG_GradedOK(M, d, degs)` | printing and grading of matrices | `SQG_ShowNonzero`, `SQG_gradedOK` (rank 2: fixed degrees) |
## | `SQG_ApplyPBW(e, Lroot)` | PBW element applied to $1$ | new |
## | `NormalCoords(A, p)`, `CoordMat(A, basis)` (GBNP) | coordinates in the normal monomials; change-of-basis matrix | same |
## | `LeftMat(A, x, basis)` (GBNP) | matrix of $y\mapsto xy$ (column convention) | same (`RightMat` is not needed here) |
## | `DerMat(A, i, basis, qm)` (GBNP) | matrix of the skew derivation $\partial_i$ | new |
## | `CountNormalWords(rl, target)` (GBNP) | normal words of a multidegree for the quotient by `rl` | new |
## | `SQG_SpecializeAt(M, indets, vals)` | substitute numerical values (with gcd cancellation) | `SQG_SpecializeAt(M, vals)` |
## | `RunPipeline(qv, exps)` (GBNP) | recompute everything from scratch at numerical values | `RunPipeline(val)` |
## | `SQG_YAction(i, p, qm, kappa)`, `YMat(A, i, basis, qm, kappa)` (GBNP), `SQG_KMatrices(qm, kappa, degs)` | action and matrix of $y_i$ on the Verma module; the matrices $K_i$ | rank 2: `SQG_YAction(i, p)`, `YMat(A, i, basis)` with global `qmat`, `kappa` |
## | `SQG_RootFactor(qm, kappa, b)` | the factor of $c(\beta)$ of the root of multidegree $b$ | new |
## | `SQG_SimpleQuotient(Yn, degs)`, `SQG_HilbertByHeight(S)`, `SQG_FirstDrop(S, degs)` | simple quotient $\mathsf L(\beta)$: dimensions by multidegree, Hilbert series, first singular degree | `SQG_SimpleHilbert(vals)` (rank 2 only) |
#############################################################################
