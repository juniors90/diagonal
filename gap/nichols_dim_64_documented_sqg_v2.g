#############################################################################
##
##  GENERATED FILE - DO NOT EDIT BY HAND.
##  Source notebook: notebook/nichols_dim_64_documented_sqg_v2.ipynb
##  The file is regenerated with `make gap` (scripts/nb2g.py).
##
#############################################################################

#############################################################################
##  [cell 1, markdown]
##
## # A rank-3 Nichols algebra of dimension 64 — generic parameters $q_{12},q_{23},q_{13}$ (GAP + GBNP)
##
## The **regular representation** of the Nichols algebra $\mathcal B(V)$ of §1, computed with $q_{12},q_{23},q_{13}$ **indeterminates**: every number is an element of $\mathbb Q(q_{12},q_{23},q_{13})$, and $q_{21}=-q_{12}^{-1}$, $q_{32}=-q_{23}^{-1}$, $q_{31}=q_{13}^{-1}$ are forced. A value of the parameters is plugged in only at the end (§15).
##
## 1. §5–6: GBNP, a small patch, and the general tools `SQG_*`;
## 2. §7–10: braiding, root vectors, relations, Gröbner basis, PBW basis;
## 3. §11–16: matrices of left multiplication, checks, numerical values, change of basis;
## 4. §17–18: the Verma module $\mathsf V(\beta)$, $c(\beta)$ and the simple quotient $\mathsf L(\beta)$;
## 5. §19–20: the rank-2 cross-check, and how to adapt the notebook.
#############################################################################

#############################################################################
##  [cell 2, markdown]
##
## # A rank-3 Nichols algebra of dimension 64 — generic parameters $q_{12},q_{23},q_{13}$ (GAP + GBNP)
##
##
## This notebook is the rank-3 counterpart of `nichols_dim_8_documented_sqg.ipynb` and follows it section by section. It computes the **regular representation**
## of the Nichols algebra $\mathcal B(V)$ defined in §1 **with $q_{12},q_{23},q_{13}$ indeterminates**: every number below is an element of the field of rational functions
## $\mathbb Q(q_{12},q_{23},q_{13})$, and $q_{21},q_{32},q_{31}$ are *not* parameters, they are forced:
## $q_{21}=-q_{12}^{-1}$, $q_{32}=-q_{23}^{-1}$, $q_{31}=q_{13}^{-1}$. A value of the parameters is plugged in only when (and if) you need it (§15).
##
## It uses the GAP package **GBNP** (non-commutative Gröbner bases) and does the following:
##
## 1. §5–6 sets up GBNP, a small patch that lets it work over $\mathbb Q(q_{12},q_{23},q_{13})$, and the general tools (prefix `SQG_`: they take the braiding matrix as an argument and work for any number of generators);
## 2. §7 builds the braiding matrix and explains, with skew derivations, **why** the edge labels are $q_{12}q_{21}=q_{23}q_{32}=-1$ and $q_{13}q_{31}=1$;
## 3. §8–9 gives the six root vectors and the eight defining relations, and computes a Gröbner basis, the dimension, the Hilbert series and the normal monomials;
## 4. §10 checks that the PBW elements $x_3^{e_6}x_{23}^{e_5}x_2^{e_4}x_{123}^{e_3}x_{12}^{e_2}x_1^{e_1}$ ($e_k\in\{0,1\}$) are a basis for **every** nonzero value of the parameters (the change-of-basis matrix is a unit of a Laurent ring), and (optional) that the eight relations really define $\mathcal B(V)$;
## 5. §11–14 gives the **matrices of left multiplication by $x_1,x_2,x_3$** and by the six root vectors in the PBW basis, over $\mathbb Q(q_{12},q_{23},q_{13})$, and checks them (relations, the fifteen commutation rules, grading, the same matrices rebuilt from the rules alone, regular representation);
## 6. §15 turns them into numerical matrices for any value of the parameters, cross-checked against a from-scratch computation at that value;
## 7. §16 shows how to get the matrices in any other basis (change of basis);
## 8. §17–18 go to the **Verma module** $\mathsf V(\beta)=\mathcal B(V)\otimes\Bbbk_\beta$: the matrices of $y_1,y_2,y_3$ and of the $K_i$ with *symbolic* $\kappa_1,\kappa_2,\kappa_3$, the six steps that give $y_{\mathrm{top}}x_{\mathrm{top}}=c(\beta)$, its closed form with one factor per positive root, and the dimension of the simple quotient $\mathsf L(\beta)$ for many weights;
## 9. §19 recomputes the rank-2 algebra with the very same functions (a control), and §20 explains how to adapt the notebook to another Nichols algebra.
##
## The by-hand derivations of everything computed here are those of rank 2 (§11.4 and §11.5 of the written notes), carried to rank 3 in the report that accompanies this notebook; this notebook is the last step, it **verifies** them.
#############################################################################

#############################################################################
##  [cell 3, markdown]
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
##   -1          -1          -1       (vertex labels q11 = q22 = q33 = -1)
##    o-----------o-----------o
##    1    -1     2    -1     3       (edge labels q12*q21 = -1, q23*q32 = -1; no edge between 1 and 3)
## ```
#############################################################################

#############################################################################
##  [cell 4, markdown]
##
## ## 2. Name of this Nichols algebra
##
## * **Cartan type $A_3$ at $q=-1$.** A diagonal braiding is of Cartan type if $q_{ii}=q$ and $q_{ij}q_{ji}=q_{ii}^{a_{ij}}$ for a Cartan matrix $(a_{ij})$.
##   Here $q=-1$ (a root of unity of order $N=2$), $a_{12}=a_{23}=-1$ and $a_{13}=0$: $q_{12}q_{21}=(-1)^{-1}=-1$, $q_{23}q_{32}=-1$ and $q_{13}q_{31}=(-1)^0=1$.
##   Hence $\mathcal B(V)\simeq u_{q}^{+}(\mathfrak{sl}_4)$ for $q=-1$: the positive part of the (Lusztig) **small quantum group of $\mathfrak{sl}_4$** at a 2nd root of unity, and
##   $$\dim\mathcal B(V)=N^{|\Phi^+|}=2^6=64 .$$
## * The dimension and the Hilbert series do **not** depend on $q_{12},q_{23},q_{13}$: all braidings with the same $q_{ii}$ and the same $q_{ij}q_{ji}$ are twist-equivalent.
##   The *matrices* do depend on them, and that dependence is what this notebook computes.
## * The $A_2$ sub-diagrams $\{1,2\}$ and $\{2,3\}$ are the rank-2 algebra of dimension 8 (with $q_{12}$, resp. $q_{23}$); the vertices $1$ and $3$ are not joined.
#############################################################################

#############################################################################
##  [cell 5, markdown]
##
## ## 3. Structure
##
## * Positive roots $\Phi^+$ of $A_3$ in the **convex order** given by the reduced expression $w_0=s_1s_2s_3s_1s_2s_1$, with their root vectors, where
##   $\mathrm{ad}_c(x)(y)=xy-\chi(\deg x,\deg y)\,yx$ is the braided commutator and $\chi(a,b)=\prod_{i,j}q_{ij}^{a_ib_j}$:
##
## $$
## \def\arraystretch{1.4}
## \begin{array}{cccc}
## \hline
## \textbf{Root}\ \beta & \textbf{Multidegree} & \textbf{Root vector}\ x_\beta & q_{\beta\beta} \\
## \hline
## \alpha_1 & (1,0,0) & x_1 & -1 \\
## \alpha_1+\alpha_2 & (1,1,0) & x_{12}=\operatorname{ad}_c(x_1)(x_2)=x_1x_2-q_{12}\,x_2x_1 & -1 \\
## \alpha_1+\alpha_2+\alpha_3 & (1,1,1) & x_{123}=\operatorname{ad}_c(x_1)(x_{23})=x_1x_{23}-q_{12}q_{13}\,x_{23}x_1 & -1 \\
## \hline
## \alpha_2 & (0,1,0) & x_2 & -1 \\
## \alpha_2+\alpha_3 & (0,1,1) & x_{23}=\operatorname{ad}_c(x_2)(x_3)=x_2x_3-q_{23}\,x_3x_2 & -1 \\
## \alpha_3 & (0,0,1) & x_3 & -1 \\
## \hline
## \end{array}
## $$
#############################################################################

#############################################################################
##  [cell 6, markdown]
##
## * $q_{\beta\beta}=-1$ for each of the six roots (for $\alpha_1+\alpha_2$: $q_{11}q_{22}q_{12}q_{21}=-1$; for $\alpha_1+\alpha_2+\alpha_3$: $(-1)^3\,q_{12}q_{21}\,q_{23}q_{32}\,q_{13}q_{31}=-1$),
##   so each root vector has height 2: $x_\beta^2=0$. This is the analogue of $x_1^2=x_2^2=x_{12}^2=0$ of rank 2.
## * **Defining relations** (eight, one in each of the multidegrees listed):
#############################################################################

#############################################################################
##  [cell 7, markdown]
##
## ### Defining relations
##
## $$
## \def\arraystretch{1.4}
## \begin{array}{cc}
## \hline
## \textbf{Relation} & \textbf{Multidegree} \\
## \hline
## x_1^2=0,\quad x_2^2=0,\quad x_3^2=0 & (2,0,0),\ (0,2,0),\ (0,0,2) \\
## \operatorname{ad}_c(x_1)(x_3)=x_1x_3-q_{13}\,x_3x_1=0 & (1,0,1) \\
## x_{12}^2=0,\quad x_{23}^2=0 & (2,2,0),\ (0,2,2) \\
## {}[x_{12},x_{23}]_c+2q_{12}\,x_2x_{123}=0 & (1,2,1) \\
## x_{123}^2=0 & (2,2,2) \\
## \hline
## \end{array}
## $$
##
## - Here $[a,b]_c=ab-\chi(\deg a,\deg b)\,ba$.
## - The vertices $1$ and $3$ are not joined, which gives the relation of multidegree $(1,0,1)$.
## - The relation of multidegree $(1,2,1)$ is the only one that is neither the square of a root vector nor a Serre-type relation; §9 shows that the other seven do not suffice.
#############################################################################

#############################################################################
##  [cell 8, markdown]
##
## * **PBW basis** (decreasing convex order, the analogue of $x_2^a x_{12}^b x_1^c$ of rank 2):
##   $$x_3^{e_6}\,x_{23}^{e_5}\,x_2^{e_4}\,x_{123}^{e_3}\,x_{12}^{e_2}\,x_1^{e_1},\qquad e_k\in\{0,1\}\quad(64\text{ elements}).$$
## * **Hilbert series** $(1+t)^3(1+t^2)^2(1+t^3)=1+3t+5t^2+8t^3+10t^4+10t^5+10t^6+8t^7+5t^8+3t^9+t^{10}$: the top degree is $10$, spanned by the product of all six root vectors,
##   $x_{\mathrm{top}}=x_3x_{23}x_2x_{123}x_{12}x_1$, of multidegree $(3,4,3)$.
## * Gröbner basis (deg-lex, $x_1<x_2<x_3$): eight elements, with leading monomials $x_1^2,\ x_2^2,\ x_3x_1,\ x_3^2,\ x_2x_1x_2x_1,\ x_3x_2x_1x_2,\ x_3x_2x_3x_2,\ x_3x_2x_1x_3x_2x_1$.
## * $\mathbb Z^3$-grading: $\deg x_i=\varepsilon_i$ (the $i$-th unit vector).
#############################################################################

#############################################################################
##  [cell 9, markdown]
##
## * Hand-derived **commutation rules** (checked by the notebook in §13). Number the roots $\gamma_1,\dots,\gamma_6$ in the convex order $x_1,x_{12},x_{123},x_2,x_{23},x_3$. For $a<b$ the product $x_{\gamma_a}x_{\gamma_b}$ is "out of order" and is rewritten as
##   $x_{\gamma_a}x_{\gamma_b}=\chi(\gamma_a,\gamma_b)\,x_{\gamma_b}x_{\gamma_a}+(\text{correction})$:
#############################################################################

#############################################################################
##  [cell 10, markdown]
##
## ### Rewriting rules
##
## $$
## \def\arraystretch{1.3}
## \begin{array}{cl|cl}
## \hline
## \textbf{\#} & \textbf{rule} & \textbf{\#} & \textbf{rule} \\
## \hline
## 1 & x_1x_{12}=-q_{12}\,x_{12}x_1 & 9 & x_{12}x_3=q_{13}q_{23}\,x_3x_{12}+x_{123} \\
## 2 & x_1x_{123}=-q_{12}q_{13}\,x_{123}x_1 & 10 & x_{123}x_2=\tfrac{q_{12}}{q_{23}}\,x_2x_{123} \\
## 3 & x_1x_2=q_{12}\,x_2x_1+x_{12} & 11 & x_{123}x_{23}=-q_{12}q_{13}\,x_{23}x_{123} \\
## 4 & x_1x_{23}=q_{12}q_{13}\,x_{23}x_1+x_{123} & 12 & x_{123}x_3=-q_{13}q_{23}\,x_3x_{123} \\
## 5 & x_1x_3=q_{13}\,x_3x_1 & 13 & x_2x_{23}=-q_{23}\,x_{23}x_2 \\
## 6 & x_{12}x_{123}=-q_{13}q_{23}\,x_{123}x_{12} & 14 & x_2x_3=q_{23}\,x_3x_2+x_{23} \\
## 7 & x_{12}x_2=-q_{12}\,x_2x_{12} & 15 & x_{23}x_3=-q_{23}\,x_3x_{23} \\
## 8 & x_{12}x_{23}=-q_{12}q_{13}q_{23}\,x_{23}x_{12}-2q_{12}\,x_2x_{123} & & \\
## \hline
## \end{array}
## $$
##
## Together with $x_\beta^2=0$ they rewrite any product of root vectors in the PBW order. (A correction appears in exactly five rules: 3, 4, 8, 9, 14.)
#############################################################################

#############################################################################
##  [cell 11, markdown]
##
## ## 4. Conventions for the matrices
##
## The PBW elements $e_1,\dots,e_{64}$ are listed in the order of **increasing total degree, then multidegree, then exponent vector** $(e_1,\dots,e_6)$ (lexicographic):
## $e_1=1$ and $e_{64}=x_{\mathrm{top}}=x_3x_{23}x_2x_{123}x_{12}x_1$.
## The matrix $L_x$ of left multiplication by $x$ acts on **column** coordinate vectors: column $j$ of $L_x$ is the coordinate vector of $x\cdot e_j$.
## (Take the transpose if you prefer row vectors.)
##
## In code, the mathematical $q_{ij}$ is `qm[i][j]`, the indeterminates are `q12`, `q23`, `q13`, and the generators are the GBNP letters `1`, `2`, `3` (printed `x1`, `x2`, `x3`).
#############################################################################

#############################################################################
##  [cell 12, markdown]
##
## ## 5. Setup: GBNP and a small patch
##
## **Loading.** `LoadPackage("GBNP")` loads the non-commutative Gröbner basis package.
##
## **Why a patch is needed.** GBNP normalizes polynomials by dividing the *list of coefficients* by its first entry
## (`pol[2] / pol[2][1]` inside `MkMonicNP`). GAP defines "list divided by scalar" only for numbers, so with coefficients in
## $\mathbb Q(q_{12},q_{23},q_{13})$ GBNP stops with *"no method found for `/`"*. Multiplying by the inverse (`pol[2] * pol[2][1]^-1`) is the
## same operation and works over any field, so we re-define that single function. For rational coefficients the result is identical to the original.
## Nothing else in GBNP needs to change (the full pipeline is checked below).
#############################################################################

# --- [cell 13, code] ---
# Wider output, because entries such as -q12^-2 are wider than plain numbers.
SizeScreen([ 4096, 4096 ]);

# --- [cell 14, code] ---
# Load the non-commutative Groebner basis package.
if LoadPackage("GBNP") <> true then
    Error("The GAP package GBNP is not installed.");
fi;

# --- [cell 15, code] ---
# Patch: normalize a polynomial with  list * c^-1  instead of  list / c  (see the text above).
if IsBoundGlobal("MkMonicNP") then
    MakeReadWriteGlobal("MkMonicNP");
    UnbindGlobal("MkMonicNP");
fi;

# --- [cell 16, code] ---
BindGlobal("MkMonicNP", function(pol)
    if pol = [ [], [] ] then
        return pol;                                  # zero polynomial
    fi;
    if IsOne(pol[2][1]) then
        return pol;                                  # already monic
    fi;
    return [ pol[1], pol[2] * pol[2][1]^-1 ];        # divide by the first coefficient
end);;

# --- [cell 17, code] ---
pol_test := [
    [ [2], [1], [0] ],
    [ 2, 4, 6 ]
];

# --- [cell 18, code] ---
PrintNP(pol_test);

# --- [cell 19, code] ---
PrintNP(MkMonicNP(pol_test));

# --- [cell 20, code] ---
# A tiny helper that prints a check and stops if it fails.
Verify := function(description, condition)
    Print("  ", description, ": ", condition, "\n");
    if condition <> true then
        Error("check failed: ", description);
    fi;
end;;

#############################################################################
##  [cell 21, markdown]
##
## `Verify(description, condition)` prints a check and stops the notebook if it fails; the lines ending in `: true` are the checks. `GBNP.ConfigPrint` makes `PrintNP` show the generators as `x1`, `x2`, `x3`.
#############################################################################

# --- [cell 22, code] ---
# Pretty-printing: generator 1 is shown as x1, generator 2 as x2, generator 3 as x3.
GBNP.ConfigPrint("x1", "x2", "x3");;

#############################################################################
##  [cell 23, markdown]
##
## ## 6. General tools (they do not depend on GBNP, nor on the rank)
##
## The functions of this section carry the prefix `SQG_`: they use only GAP, never a GBNP function, and they take the braiding matrix `qm` as an argument,
## so they work for any number of generators.
##
## **Polynomials.** A non-commutative polynomial is a pair `[ monomials, coefficients ]`; a monomial is a list of generator indices (`[1,2]` is $x_1x_2$, and `[]` is the identity).
## `SQG_MulPoly` is the distributive product (concatenation of words, product of coefficients; **no relation is applied**: reducing modulo the relations is done afterwards by `StrongNormalFormNP`),
## `SQG_AddPoly(p, r, c)` is $p+c\,r$, `SQG_Gen(i)` is the generator $x_i$, and `SQG_Product(list)` multiplies a list of polynomials from left to right.
## The coefficients are elements of $\mathbb Q(q_{12},q_{23},q_{13})$, e.g. $x_{12}=x_1x_2-q_{12}\,x_2x_1$ is the pair `[ [ [1,2], [2,1] ], [ 1, -q12 ] ]`.
#############################################################################

# --- [cell 24, code] ---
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

# --- [cell 25, code] ---
# p + c * r  (c a scalar).
SQG_AddPoly := function(p, r, c)
    return [ Concatenation(p[1], r[1]), Concatenation(p[2], List(r[2], z -> c * z)) ];
end;;

# --- [cell 26, code] ---
# The generator x_i as a polynomial, and the product of a list of polynomials (left to right).
SQG_Gen := i -> [ [ [i] ], [ 1 ] ];;

# --- [cell 27, code] ---
SQG_Product := function(list)
    local result, p;
    result := [ [ [] ], [ 1 ] ];                    # the identity
    for p in list do
        result := SQG_MulPoly(result, p);
    od;
    return result;
end;;

# --- [cell 28, code] ---
# Example: x1 x2 - 3 x2 x1 .
x1 := SQG_Gen(1);;  
x2 := SQG_Gen(2);;
p  := SQG_AddPoly(SQG_MulPoly(x1, x2), SQG_MulPoly(x2, x1), -3);;
PrintNP(p);

#############################################################################
##  [cell 29, markdown]
##
## `SQG_PolyEqual(p, r)` compares two cleaned polynomials (same monomials, coefficients equal as elements of the field). GAP does not always recognize a rational function and an integer as "equal" when they are stored in different forms, so the coefficients are compared through differences with `IsZero`.
#############################################################################

# --- [cell 30, code] ---
SQG_PolyEqual := function(p, r)
    return p[1] = r[1] and ForAll([1..Length(p[2])], i -> IsZero(p[2][i] - r[2][i]));
end;;

#############################################################################
##  [cell 31, markdown]
##
## **Braiding and braided commutators.** `SQG_BraidingFromDiagram` builds the matrix $(q_{ij})$ from the data of the diagram:
## `d[i]` is $q_{ii}$, `edge[i][j]` (for $i<j$) is the edge label $q_{ij}q_{ji}$, and `upper[i][j]` (for $i<j$) is the entry $q_{ij}$ that is chosen (an indeterminate or a number);
## then $q_{ji}=\mathrm{edge}_{ij}/q_{ij}$. `SQG_Chi(qm, a, b)` is $\chi(a,b)=\prod_{i,j}q_{ij}^{a_ib_j}$ for multidegrees $a,b$.
#############################################################################

# --- [cell 32, code] ---
# The braiding matrix (q_ij) from the generalized Dynkin diagram
# (at least two vertices).
#   d     : the vertex labels q_ii.
#   edge  : edge[i][j] = q_ij * q_ji  for i < j.
#   upper : upper[i][j] = q_ij        for i < j
#           (an indeterminate or a number); then q_ji = edge[i][j] / q_ij.
SQG_BraidingFromDiagram := function(d, edge, upper)
    local n,   # number of vertices of the diagram = number of generators x_1, ..., x_n
          qm,  # the n x n braiding matrix (q_ij) that is built and returned
          i,   # row index: the vertex i
          j;   # column index: a vertex j > i, joined to i by the edge edge[i][j]
    n  := Length(d); # n x n matrix of zeros in the same field as the entries of upper
    qm := List([1..n], i -> List([1..n], j -> 0 * upper[1][2]));
    for i in [1..n] do
        qm[i][i] := d[i];                           # diagonal: q_ii
        for j in [i+1..n] do
            qm[i][j] := upper[i][j];                # above the diagonal: q_ij (chosen)
            qm[j][i] := edge[i][j] / upper[i][j];   # below the diagonal: q_ji = (q_ij q_ji) / q_ij
        od;
    od;
    return qm;
end;;

# --- [cell 33, code] ---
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
##  [cell 34, markdown]
##
## `SQG_AdC(qm, x, a, y, b)` is the **braided commutator** $\mathrm{ad}_c(x)(y)=xy-\chi(a,b)\,yx$ of two polynomials $x$, $y$ of multidegrees $a$ and $b$.
#############################################################################

# --- [cell 35, code] ---
# Braided commutator x*y - chi(a,b) y*x of two polynomials of multidegrees a and b.
SQG_AdC := function(qm, x, a, y, b)
    return SQG_AddPoly(SQG_MulPoly(x, y), SQG_MulPoly(y, x), - SQG_Chi(qm, a, b));
end;;

#############################################################################
##  [cell 36, markdown]
##
## **Polynomials on matrices.** The root vectors and the relations are written only once, as polynomials. To see that some matrices $M_1,\dots,M_n$ satisfy them
## (the operators $L_{x_i}$ of §12 and $y_i$ of §17) one replaces each generator $x_i$ by $M_i$: `SQG_EvalPoly(p, M)` is the matrix $p(M_1,\dots,M_n)$, computed with the usual `*` and `+` of GAP.
#############################################################################

# --- [cell 37, code] ---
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

# --- [cell 38, code] ---
# Example: the polynomial x1 x2 - 3 x2 x1 from above on the matrices x1 -> E12 and x2 -> E21 (so x1 x2 -> E11 and x2 x1 -> E22).
Display(SQG_EvalPoly(p, [ [ [0,1], [0,0] ], [ [0,0], [1,0] ] ]));

#############################################################################
##  [cell 39, markdown]
##
## **Skew derivations.** The Nichols algebra is $T(V)/\mathcal J$, where $\mathcal J=\bigoplus_{m\ge2}\mathcal J^m$ is the largest graded ideal of $T(V)^{\ge2}$ stable under the
## **skew derivations** $\partial_1,\partial_2,\partial_3$ (with $\partial_i(x_j)=\delta_{i,j}$); equivalently, for $m\ge2$, $x\in\mathcal J^m$ iff $\partial_i(x)\in\mathcal J^{m-1}$ for every $i$. They satisfy
## $$\partial_i(xy)=x\,\partial_i(y)+\partial_i(x)\,(g_i\cdot y),\qquad g_i\cdot x_j=q_{ij}\,x_j .$$
## On a monomial $a_1\cdots a_m$ this gives $\partial_i(a_1\cdots a_m)=\sum_{k:\ a_k=i} a_1\cdots a_{k-1}\ \big(\prod_{l>k}q_{i,a_l}\big)\ a_{k+1}\cdots a_m$ (the letter $a_k$ is removed and the factors $q_{i,a_l}$ are collected into a scalar).
## `SQG_SkewDer(i, p, qm)` computes it. `SQG_MultiDegree(w, n)` is the $\mathbb Z^n$-degree of a word and `SQG_RelationDegree(r, n)` returns the multidegree of a polynomial if all its monomials have the same one (and `fail` otherwise).
#############################################################################

# --- [cell 40, code] ---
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

# --- [cell 41, code] ---
# Multidegree of a word, and of a polynomial whose monomials all have the same one (fail otherwise).
SQG_MultiDegree := function(w, n)
    return List([1..n], i -> Number(w, a -> a = i));
end;;

# --- [cell 42, code] ---
SQG_RelationDegree := function(r, n)
    local degrees;
    degrees := Set(List(r[1], w -> SQG_MultiDegree(w, n)));
    if Length(degrees) = 1 then
        return degrees[1];
    fi;
    return fail;
end;;

#############################################################################
##  [cell 43, markdown]
##
## **Printing matrices.** The matrices below have 64 rows and columns, but they are sparse: `SQG_ShowNonzero(M)` prints only the nonzero entries `(row,column) = value`.
## `SQG_GradedOK(M, d, degs)` tests that $M$ is homogeneous of $\mathbb Z^n$-degree $d$ for the list `degs` of degrees of the basis vectors (entry $(i,j)\neq0\Rightarrow \deg_i=\deg_j+d$).
#############################################################################

# --- [cell 44, code] ---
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

# --- [cell 45, code] ---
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
##  [cell 46, markdown]
##
## **Cancelling fractions.** GAP does not always cancel the common factors of multivariate rational functions (an entry equal to $1$ can be stored as `q23^2/q23^2`).
## `SQG_Cancel(f)` divides numerator and denominator by their gcd, and `SQG_CancelMat(M)` does it for every entry; the matrix functions below apply it to their results, so that the printed entries are in lowest terms.
#############################################################################

# --- [cell 47, code] ---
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

# --- [cell 48, code] ---
SQG_CancelMat := M -> List(M, row -> List(row, SQG_Cancel));;

#############################################################################
##  [cell 49, markdown]
##
## **Tables.** Every table of this notebook is drawn by one function, `SQG_Table(t)`. The data are put in a record whose structure is the one the function expects:
##
## * `columns`: the list of the names of the columns (strings);
## * `rows`: the list of the rows, each one a list with one entry for each column (integers, fractions, strings, lists, ...);
## * `index` (optional): `true` for the row numbers $0,1,2,\dots$, or a list with one label for each row; without it there is no index column;
## * `title` (optional): a caption above the table.
#############################################################################

#############################################################################
##  [cell 50, markdown]
##
## In Jupyter the table is an HTML table in the style of pandas (a `DataFrame`); in plain GAP (the `.g` files, `make test`) the same table is printed as aligned text. To see a table, call `SQG_Table` as the **last statement of a cell**, ending with a single `;`.
#############################################################################

#############################################################################
##  [cell 51, markdown]
##
## `SQG_Table(t)` builds the table of the record `t`. It checks that every row has one entry for each column, and returns the HTML table together with its text version (a `JupyterRenderable`); when Jupyter is not there it prints the text version instead.
#############################################################################

# --- [cell 52, code] ---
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

# --- [cell 53, code] ---
# Example: the format of the record (two rows of the rank-2 table of section 19).
SQG_Table(rec(
    title   := "A table: columns, rows, index and title",
    columns := [ "kappa1", "kappa2", "c", "Hilbert series of L", "dim" ],
    rows    := [ [ 2, 3, -7, [ 1, 2, 2, 2, 1 ], 8 ],
                 [ 2, -1/2, 0, [ 1, 2, 1, 0, 0 ], 4 ] ],
    index   := true ));

#############################################################################
##  [cell 54, markdown]
##
## ## 7. The parameters, the braiding matrix, and why the edge labels are $-1,-1,1$
##
## `q12`, `q23` and `q13` are **indeterminates over $\mathbb Q$**; all computations take place in $\mathbb Q(q_{12},q_{23},q_{13})$.
## The diagram of §1 is encoded by the vertex labels, the edge labels and the three chosen entries; the other three entries of the braiding are forced by $q_{12}q_{21}=-1$, $q_{23}q_{32}=-1$, $q_{13}q_{31}=1$.
#############################################################################

# --- [cell 55, code] ---
# Number of generators and the three indeterminates.
n   := 3;;
q12 := Indeterminate(Rationals, "q12");;
q23 := Indeterminate(Rationals, "q23");;
q13 := Indeterminate(Rationals, "q13");;

# --- [cell 56, code] ---
# The diagram of section 1:  vertex labels q_ii, edge labels q_ij q_ji (i < j) and the chosen entries q_ij (i < j).
vertexLabels := [ -1, -1, -1 ];;

# --- [cell 57, code] ---
edgeLabels   := [ [ 0, -1,  1 ],
                  [ 0,  0, -1 ],
                  [ 0,  0,  0 ] ];;

# --- [cell 58, code] ---
upperEntries := [ [ 0, q12, q13 ],
                  [ 0,  0,  q23 ],
                  [ 0,  0,  0   ] ];;

# --- [cell 59, code] ---
# The braiding matrix (q_ij).
qm := SQG_BraidingFromDiagram(vertexLabels, edgeLabels, upperEntries);;

# --- [cell 60, code] ---
Display(qm);

# --- [cell 61, code] ---
Verify("q12 q21 = -1", IsZero(qm[1][2] * qm[2][1] + 1));
Verify("q23 q32 = -1", IsZero(qm[2][3] * qm[3][2] + 1));
Verify("q13 q31 =  1", IsZero(qm[1][3] * qm[3][1] - 1));

#############################################################################
##  [cell 62, markdown]
##
## ### Why these edge labels (optional check with skew derivations)
##
## The cells below treat **all the entries of the braiding as independent indeterminates** `g12, g21, ...` and compute, for a pair $i\ne j$ and $x_{ij}=x_ix_j-q_{ij}\,x_jx_i$:
##
## * $\partial_i(x_{ij})=0$ and $\partial_j(x_{ij})=(1-q_{ij}q_{ji})\,x_i$ — so if $q_{ij}q_{ji}\ne1$, $x_{ij}$ is a genuine nonzero element of the Nichols algebra, and if $q_{ij}q_{ji}=1$ then $x_{ij}=0$ already in degree 2 (this is the relation $x_1x_3-q_{13}x_3x_1=0$: no edge between $1$ and $3$);
## * $\partial_j(x_{ij}^2)\equiv(1-q_{ij}^2q_{ji}^2)\,x_ix_jx_i \pmod{x_i^2,\,x_j^2}$ and $\partial_i(x_{ij}^2)=0$.
##
## Since $x_ix_jx_i\neq0$ in $\mathcal B(V)$, the element $x_{ij}^2$ lies in the Nichols ideal iff $1-q_{ij}^2q_{ji}^2=0$, i.e. $q_{ij}q_{ji}=\pm1$.
## The case $q_{ij}q_{ji}=1$ gives $x_{ij}=0$; so for a nonzero $x_{ij}$ with $x_{ij}^2=0$ we need $q_{ij}q_{ji}=-1$. This is the label of the edges $1\!-\!2$ and $2\!-\!3$.
#############################################################################

# --- [cell 63, code] ---
# All the entries of the braiding are independent indeterminates here (no relation imposed).
gg := List([1..3], i -> List([1..3], j -> Indeterminate(Rationals, Concatenation("g", String(i), String(j)))));;
for i in [1..3] do
    gg[i][i] := -1;
od;
Display(gg);

# --- [cell 64, code] ---
# x_ij = x_i x_j - g_ij x_j x_i  and the reduction modulo x_i^2 = x_j^2 = 0.
SQG_XIJ := function(i, j, qm)
    return SQG_AddPoly(SQG_MulPoly(SQG_Gen(i), SQG_Gen(j)), SQG_MulPoly(SQG_Gen(j), SQG_Gen(i)), -qm[i][j]);
end;;

# --- [cell 65, code] ---
for pr in [ [1,2], [2,3], [1,3] ] do
    i := pr[1];  j := pr[2];
    xij := SQG_XIJ(i, j, gg);
    di  := StrongNormalFormNP(SQG_SkewDer(i, xij, gg), []);
    dj  := StrongNormalFormNP(SQG_SkewDer(j, xij, gg), []);
    Verify(Concatenation("d", String(i), "(x", String(i), String(j), ") = 0"), di = [ [], [] ]);
    Verify(Concatenation("d", String(j), "(x", String(i), String(j), ") = (1 - g", String(i), String(j), " g", String(j), String(i), ") x", String(i)),
           SQG_PolyEqual(dj, [ [ [i] ], [ 1 - gg[i][j] * gg[j][i] ] ]));
od;

# --- [cell 66, code] ---
# The squares x_ij^2 and their derivatives, reduced modulo the relations x_i^2 = x_j^2 = 0 (they hold in degree <= 3).
for pr in [ [1,2], [2,3] ] do
    i := pr[1];  j := pr[2];
    xij  := SQG_XIJ(i, j, gg);
    sq   := SQG_MulPoly(xij, xij);
    GB0  := SGrobner([ SQG_MulPoly(SQG_Gen(i), SQG_Gen(i)), SQG_MulPoly(SQG_Gen(j), SQG_Gen(j)) ]);
    Verify(Concatenation("d", String(i), "(x", String(i), String(j), "^2) = 0"), StrongNormalFormNP(SQG_SkewDer(i, sq, gg), []) = [ [], [] ]);
    djsq := StrongNormalFormNP(SQG_SkewDer(j, sq, gg), GB0);
    Verify(Concatenation("d", String(j), "(x", String(i), String(j), "^2) = (1 - (g", String(i), String(j), " g", String(j), String(i), ")^2) x", String(i), "x", String(j), "x", String(i), "  mod (x", String(i), "^2, x", String(j), "^2)"),
           SQG_PolyEqual(djsq, [ [ [i,j,i] ], [ 1 - (gg[i][j] * gg[j][i])^2 ] ]));
od;

# --- [cell 67, code] ---
# With the edge labels of section 1:  1 - q12 q21 = 2,  1 - q23 q32 = 2  (the two edges),  1 - q13 q31 = 0  (no edge),  and 1 - (q q')^2 = 0 on the two edges.
Verify("1 - q12 q21 = 2 and 1 - q23 q32 = 2", IsZero(1 - qm[1][2]*qm[2][1] - 2) and IsZero(1 - qm[2][3]*qm[3][2] - 2));
Verify("1 - q13 q31 = 0", IsZero(1 - qm[1][3]*qm[3][1]));
Verify("1 - (q12 q21)^2 = 0 and 1 - (q23 q32)^2 = 0", IsZero(1 - (qm[1][2]*qm[2][1])^2) and IsZero(1 - (qm[2][3]*qm[3][2])^2));

#############################################################################
##  [cell 68, markdown]
##
## ## 8. Root vectors and defining relations
##
## The list of root multidegrees `rdeg`, the heights, and the two functions `SQG_RootVectors` and `SQG_RelsOf` are the **only part of the notebook that is specific to this algebra**
## (see §20): everything else takes them as data. `SQG_RootVectors(qm)` returns the root vectors in convex order $(x_1,x_{12},x_{123},x_2,x_{23},x_3)$ as polynomials of the free algebra,
## and `SQG_RelsOf(qm)` returns the eight defining relations of §3. To evaluate them on matrices (§13, §18), `SQG_EvalPoly` replaces the generators by the matrices.
##
## The eight relations are the presentation of $\mathcal B(V)$ taken from the literature, as the relations $x_1^2=x_2^2=x_{12}^2=0$ are in rank 2: the squares $x_\beta^2=0$ of the root vectors, the relation
## $\mathrm{ad}_c(x_1)(x_3)=0$ of the two non-adjacent vertices, and the one relation of multidegree $(1,2,1)$. That these eight relations are in the Nichols ideal and generate it is **re-checked by computer** at the end of §10 (optional).
#############################################################################

# --- [cell 69, code] ---
# Multidegrees of the positive roots (convex order) and the heights of the root vectors (x_beta^2 = 0).
rdeg    := [ [1,0,0], [1,1,0], [1,1,1], [0,1,0], [0,1,1], [0,0,1] ];;
heights := [ 2, 2, 2, 2, 2, 2 ];;

#############################################################################
##  [cell 70, markdown]
##
## `SQG_RootVectors(qm)` returns the six root vectors $(x_1,x_{12},x_{123},x_2,x_{23},x_3)$ (convex order) as polynomials:
## $x_{12}=\mathrm{ad}_c(x_1)(x_2)$, $x_{23}=\mathrm{ad}_c(x_2)(x_3)$ and $x_{123}=\mathrm{ad}_c(x_1)(x_{23})$.
#############################################################################

# --- [cell 71, code] ---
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
##  [cell 72, markdown]
##
## `SQG_RelsOf(qm)` returns the eight defining relations, by increasing multidegree: $x_1^2$, $x_2^2$, $x_3^2$, $x_1x_3-q_{13}x_3x_1$, $x_{12}^2$, $x_{23}^2$,
## $[x_{12},x_{23}]_c+2q_{12}\,x_2x_{123}$ and $x_{123}^2$.
#############################################################################

# --- [cell 73, code] ---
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

# --- [cell 74, code] ---
roots := SQG_RootVectors(qm);;
rels  := SQG_RelsOf(qm);;

#############################################################################
##  [cell 75, markdown]
##
## The root vectors, as printed by GBNP (`PrintNP`):
#############################################################################

# --- [cell 76, code] ---
rootNames := [ "x1", "x12", "x123", "x2", "x23", "x3" ];;
for k in [1..6] do
    Print("  ", rootNames[k], " = ");  
    PrintNP(roots[k]);
od;

# --- [cell 77, code] ---
Verify("q_beta,beta = -1 for the six positive roots", ForAll(rdeg, b -> IsZero(SQG_Chi(qm, b, b) + 1)));
Verify("each relation is homogeneous (all its monomials have one multidegree)",
       ForAll(rels, r -> SQG_RelationDegree(r, n) <> fail));
Print("  multidegrees of the eight relations: ", List(rels, r -> SQG_RelationDegree(r, n)), "\n");

#############################################################################
##  [cell 78, markdown]
##
## The eight relations, as polynomials of the free algebra (they are not reduced; the Gröbner basis of the next section is their reduced form):
#############################################################################

# --- [cell 79, code] ---
PrintNPList(rels);;

#############################################################################
##  [cell 80, markdown]
##
## ## 9. Gröbner basis, dimension, Hilbert series and normal monomials
##
## `SGrobner` computes a (reduced) Gröbner basis of the ideal generated by the relations for the length-lexicographic order with $x_1<x_2<x_3$.
## The data of the algebra $\mathbb Q(q_{12},q_{23},q_{13})\langle x_1,x_2,x_3\rangle/I$ (the Gröbner basis `GB`, the normal monomials `B`, the dimension `dim`
## and the `one` of the coefficient field) is bundled **by hand** into a record `A`, so that the later functions (`NormalCoords`, `LeftMat`, ...) work for *any* quotient algebra, not only this one.
## There is no wrapper function: the three GBNP calls (`SGrobner`, `BaseQA`, `DimQA`) appear explicitly in one cell, and everything after it only reads the record `A`.
## `BaseQA` returns the normal monomials as polynomials `[ [mon], [1] ]`, so we keep only the monomial; `DimQA(GB, 3)` is the dimension of the quotient algebra with 3 generators.
#############################################################################

# --- [cell 81, code] ---
# Build the quotient data inline.
#   GB  : reduced Groebner basis of the relations.
#   B   : normal monomials (the last argument 0 of BaseQA means "all of them", which terminates only if the quotient is finite-dimensional).
#   one : the "one" of the coefficient field (used to put every coordinate in that field).
GB := SGrobner(rels);;
B  := List(BaseQA(GB, n, 0), p -> p[1][1]);;
A  := rec( GB := GB, B := B, dim := DimQA(GB, n), one := One(q12) );;

# --- [cell 82, code] ---
Print("Groebner basis (", Length(A.GB), " elements):\n");
PrintNPList(A.GB);
Print("\nDimension of the Nichols algebra = ", A.dim, "\n");

# --- [cell 83, code] ---
# Hilbert series: number of normal monomials of each degree.
hilb := List([0..Maximum(List(A.B, Length))], d -> Number(A.B, m -> Length(m) = d));;
Print("Dimension by degree (0,1,2,...): ", hilb, "\n");

#############################################################################
##  [cell 84, markdown]
##
## The graded dimensions (the Hilbert series) as a table drawn by `SQG_Table`: one column for each degree $d$, and the total at the end.
#############################################################################

# --- [cell 85, code] ---
SQG_Table(rec(
    columns := Concatenation([ "degree" ], List([0..Length(hilb)-1], String), [ "total" ]),
    rows    := [ Concatenation([ "dim" ], hilb, [ Sum(hilb) ]) ] ));

#############################################################################
##  [cell 86, markdown]
##
## The leading monomials of the Gröbner basis are
## $$\begin{aligned}&x_1^2,\ x_2^2,\ x_3x_1,\ x_3^2,\\ &x_2x_1x_2x_1,\ x_3x_2x_1x_2,\ x_3x_2x_3x_2,\ x_3x_2x_1x_3x_2x_1,\end{aligned}$$
## and the normal monomials are the words that contain none of them.
## The expected Hilbert series is the product $\prod_{\beta\in\Phi^+}(1+t^{|\beta|})$, computed by `SQG_PBWHilbert(lengths, heights)` (the product of $1+t^{|\beta|}+\dots+t^{(h_\beta-1)|\beta|}$, one factor per root).
#############################################################################

# --- [cell 87, code] ---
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

# --- [cell 88, code] ---
Verify("dim = 64", A.dim = 64);
Verify("Groebner basis: leading monomials x1^2, x2^2, x3x1, x3^2, x2x1x2x1, x3x2x1x2, x3x2x3x2, x3x2x1x3x2x1",
       Set(List(A.GB, g -> g[1][1])) = Set([ [1,1], [2,2], [3,1], [3,3], [2,1,2,1], [3,2,1,2], [3,2,3,2], [3,2,1,3,2,1] ]));
Verify("Hilbert series = prod (1 + t^|beta|) over the six positive roots",
       hilb = SQG_PBWHilbert(List(rdeg, Sum), heights));
Verify("Hilbert series = [1,3,5,8,10,10,10,8,5,3,1]", hilb = [1,3,5,8,10,10,10,8,5,3,1]);

#############################################################################
##  [cell 89, markdown]
##
## ### Why the relation of multidegree $(1,2,1)$ is needed
##
## The seven relations that are squares of root vectors or Serre-type ($x_i^2$, $x_1x_3-q_{13}x_3x_1$, $x_{12}^2$, $x_{23}^2$, $x_{123}^2$) do **not** define $\mathcal B(V)$:
## in multidegree $(1,2,1)$ the quotient by them is too big. The cells count the normal words of that multidegree for the quotient by seven relations and by all eight
## (`SGrobnerTrunc` is the Gröbner basis truncated at the degree of the multidegree, $4$; the count is done at the numerical values $q_{12}=2,\ q_{23}=3,\ q_{13}=5$, which is enough to
## show that the seven relations alone do not suffice), and compare with the number of normal monomials of that multidegree in the generic computation above.
#############################################################################

# --- [cell 90, code] ---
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

# --- [cell 91, code] ---
# Numerical values of the parameters (q12, q23, q13) = (2, 3, 5).
qmNum   := SQG_BraidingFromDiagram(vertexLabels, edgeLabels, [ [0, 2, 5], [0, 0, 3], [0, 0, 0] ]);;
relsNum := SQG_RelsOf(qmNum);;

# --- [cell 92, code] ---
dim121 := Number(A.B, w -> SQG_MultiDegree(w, n) = [1,2,1]);;

# --- [cell 93, code] ---
Print("  normal monomials of multidegree (1,2,1) in the generic computation: ", dim121, "\n");
Print("  normal words of multidegree (1,2,1), seven relations:  ", CountNormalWords(relsNum{[1,2,3,4,5,6,8]}, [1,2,1]), "\n");
Print("  normal words of multidegree (1,2,1), eight relations:  ", CountNormalWords(relsNum, [1,2,1]), "\n");
Verify("the relation of multidegree (1,2,1) is necessary (5 words without it, 4 with it)",
       CountNormalWords(relsNum{[1,2,3,4,5,6,8]}, [1,2,1]) = 5 and CountNormalWords(relsNum, [1,2,1]) = dim121);

#############################################################################
##  [cell 94, markdown]
##
## ## 10. The PBW basis of the board and the change of coordinates
##
## $$e_1,\dots,e_{64}=\ x_3^{e_6}\,x_{23}^{e_5}\,x_2^{e_4}\,x_{123}^{e_3}\,x_{12}^{e_2}\,x_1^{e_1}\qquad(e_k\in\{0,1\}),$$
## in the order of §4: $e_1=1$, $e_{64}=x_3x_{23}x_2x_{123}x_{12}x_1$.
##
## `NormalCoords(A, p)` reduces `p` to its normal form modulo the Gröbner basis and returns its coordinate vector in the basis `A.B` of normal monomials
## (it uses `StrongNormalFormNP`, hence no prefix). `CoordMat(A, basis)` stacks these vectors as rows: this is the **change-of-basis matrix** $P$ from the normal monomials to `basis`
## (row $i$ = coordinates of `basis[i]` in `A.B`). A list of 64 polynomials is a basis iff $\det P\neq0$.
#############################################################################

# --- [cell 95, code] ---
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

# --- [cell 96, code] ---
# Change-of-basis matrix: row i = coordinates of basis[i] in the normal monomials.
CoordMat := function(A, basis)
    return List(basis, e -> NormalCoords(A, e));
end;;

#############################################################################
##  [cell 97, markdown]
##
## For the exponent vectors $e=(e_1,\dots,e_6)$, $0\le e_k<h_k$ (here $h_k=2$), the PBW element is $x_{\beta_6}^{e_6}\cdots x_{\beta_1}^{e_1}$ (decreasing convex order).
## `SQG_PBWExponents` lists the exponent vectors sorted as in §4, `SQG_PBWDegree` gives the multidegree $\sum_k e_k\beta_k$ and `SQG_PBWElement` builds the polynomial; `SQG_PBWName` gives a readable name.
#############################################################################

# --- [cell 98, code] ---
# Multidegree  sum_k e_k * beta_k  of the PBW element with exponent vector e.
SQG_PBWDegree := function(e, rdeg)
    return Sum([1..Length(e)], k -> e[k] * rdeg[k]);
end;;

# --- [cell 99, code] ---
# All exponent vectors (0 <= e_k < heights[k]), sorted by total degree, then multidegree, then e itself.
SQG_PBWExponents := function(heights, rdeg)
    local exps;
    exps := Cartesian(List(heights, h -> [0..h-1]));
    SortBy(exps, e -> [ Sum(SQG_PBWDegree(e, rdeg)), SQG_PBWDegree(e, rdeg), e ]);
    return exps;
end;;

# --- [cell 100, code] ---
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

# --- [cell 101, code] ---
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

# --- [cell 102, code] ---
pbwExps  := SQG_PBWExponents(heights, rdeg);;
degs     := List(pbwExps, e -> SQG_PBWDegree(e, rdeg));;          # Z^3-degrees of the basis vectors
pbw      := List(pbwExps, e -> SQG_PBWElement(e, roots));;
pbwNames := List(pbwExps, e -> SQG_PBWName(e, rootNames));;

# --- [cell 103, code] ---
Print("  first 12 basis elements: ", pbwNames{[1..12]}, "\n");
Print("  last 3 basis elements:   ", pbwNames{[62..64]}, "\n");

# --- [cell 104, code] ---
Verify("64 PBW elements; the first is 1 and the last is x3 x23 x2 x123 x12 x1",
       Length(pbw) = 64 and pbwExps[1] = [0,0,0,0,0,0] and pbwExps[64] = [1,1,1,1,1,1]);
Verify("each PBW element is homogeneous of the multidegree sum e_k beta_k",
       ForAll([1..64], i -> SQG_RelationDegree(pbw[i], n) = degs[i]));

#############################################################################
##  [cell 105, markdown]
##
## **How the 64 multidegrees are distributed.** The $\mathbb Z^3$-grading splits the basis into blocks; the number of blocks of each size is printed (it is the data behind the "38 multidegrees" used in §18).
#############################################################################

# --- [cell 106, code] ---
Print("  multidegrees (distinct):  ", Length(Set(degs)), "\n");
SQG_Table(rec(
    columns := [ "block size", "multidegrees", "basis vectors" ],
    rows    := List(Collected(List(Set(degs), d -> Number(degs, x -> x = d))), r -> [ r[1], r[2], r[1] * r[2] ]) ));

#############################################################################
##  [cell 107, markdown]
##
## **The PBW elements are a basis for every nonzero value of the parameters.** Over $\mathbb Q(q_{12},q_{23},q_{13})$ the 64 elements are a basis iff $\det P\neq0$; they are a basis for
## **every** specialization $q_{12},q_{23},q_{13}\neq0$ exactly when $\det P$ is a unit of the Laurent ring $\mathbb Z[q_{12}^{\pm1},q_{23}^{\pm1},q_{13}^{\pm1}]$, i.e. $\pm$ a monomial.
## `SQG_IsLaurentUnit(f)` tests that; `SQG_IsLaurent(f)` tests that an entry is a Laurent polynomial (no pole at nonzero values of the parameters).
#############################################################################

# --- [cell 108, code] ---
# f is a unit of the Laurent ring: numerator and denominator are monomials with coefficient 1 or -1.
SQG_IsLaurentUnit := function(f)
    local parts;
    if not IsRationalFunction(f) then
        return f in [ 1, -1 ];
    fi;
    parts := List([ NumeratorOfRationalFunction(f), DenominatorOfRationalFunction(f) ], ExtRepPolynomialRatFun);
    return ForAll(parts, e -> Length(e) = 2 and e[2] in [ 1, -1 ]);
end;;

# --- [cell 109, code] ---
# Every entry has a monomial denominator: the entry is a Laurent polynomial (no pole at nonzero values of the parameters).
SQG_IsLaurent := function(f)
    if not IsRationalFunction(f) then
        return true;
    fi;
    return Length(ExtRepPolynomialRatFun(DenominatorOfRationalFunction(f))) = 2;
end;;

# --- [cell 110, code] ---
P    := CoordMat(A, pbw);;
detP := DeterminantMat(P);;
Print("det P = ", detP, "\n");
Verify("det P is a unit of the Laurent ring Z[q12^+-1, q23^+-1, q13^+-1]", SQG_IsLaurentUnit(detP));
Print("  => the 64 PBW elements are a basis of B(V) for all q12, q23, q13 <> 0.\n");

#############################################################################
##  [cell 111, markdown]
##
## ### Optional check: the eight relations define $\mathcal B(V)$
##
## As in rank 2, the presentation of §8 is taken from the literature, and nothing after this check depends on it. Here it is verified by computer, so that neither the presentation nor the dimension $64$ has to be quoted.
## Let $I$ be the ideal generated by the eight relations, $Q=T(V)/I$ (the algebra of dimension 64 computed above) and $\mathcal J$ the kernel of $T(V)\to\mathcal B(V)$, so $\mathcal B(V)=T(V)/\mathcal J$.
## Two facts give $I=\mathcal J$:
##
## * **(a) $I\subseteq\mathcal J$.** The relations are homogeneous for the $\mathbb Z^3$-grading, so $g_i$ acts on each of them by a scalar and, by the Leibniz rule $\partial_i(xy)=x\,\partial_i(y)+\partial_i(x)(g_i\cdot y)$,
##   $\partial_i(I)\subseteq I$ as soon as $\partial_i(r)\in I$ for each *generator* $r$ of $I$. Then induction on the degree with the criterion "$x\in\mathcal J^m$ iff $\partial_i(x)\in\mathcal J^{m-1}$ for all $i$" gives $I\subseteq\mathcal J$.
##   In the computation: the normal form of $\partial_i(r)$ is $0$ for the eight relations and the three derivations.
#############################################################################

#############################################################################
##  [cell 112, markdown]
##
## * **(b) $\mathcal J\subseteq I$.** By (a) the derivations descend to $Q$, and $\mathcal J/I$ is a graded ideal of $Q$ stable under all $\partial_i$. If it were nonzero, an element $x\neq0$ of minimal degree $m\ge2$ in it would satisfy
##   $\partial_i(x)\in(\mathcal J/I)^{m-1}=0$ for all $i$, i.e. $x$ would lie in the joint kernel of $\partial_1,\partial_2,\partial_3$ on $Q$. But that kernel is $\Bbbk\cdot1$ (degree 0): the **stacked matrix** of the three derivations has rank $\dim Q-1=63$.
##
## `DerMat(A, i, basis, qm)` is the matrix of $\partial_i$ on $Q$ in the given basis (column convention); it uses `NormalCoords`, hence no prefix.
#############################################################################

# --- [cell 113, code] ---
# Matrix of the skew derivation d_i on the quotient algebra, in the given basis (column j = coordinates of d_i(basis[j])).
DerMat := function(A, i, basis, qm)
    local Pinv;
    Pinv := CoordMat(A, basis)^-1;
    return SQG_CancelMat( TransposedMat( List(basis, e -> NormalCoords(A, SQG_SkewDer(i, e, qm)) * Pinv) ) );
end;;

# --- [cell 114, code] ---
# (a)  d_i(r) = 0 in the quotient, for every relation r and every i.
for k in [1..Length(rels)] do
    Verify(Concatenation("relation ", String(k), ", multidegree ", String(SQG_RelationDegree(rels[k], n)),
                         ": d_1(r), d_2(r), d_3(r) vanish in the quotient"),
           ForAll([1..n], i -> IsZero(NormalCoords(A, SQG_SkewDer(i, rels[k], qm)))));
od;

# --- [cell 115, code] ---
# (b)  the stacked matrix of the three derivations has rank dim - 1.
D := List([1..n], i -> DerMat(A, i, pbw, qm));;
Verify("d_i lowers the Z^3-degree by e_i (i = 1,2,3)",
       ForAll([1..n], i -> SQG_GradedOK(D[i], -IdentityMat(n)[i], degs)));
Print("  rank of the stacked derivations = ", RankMat(Concatenation(D)), "\n");
Verify("rank = dim - 1 = 63: the common kernel of the derivations is the constants",
       RankMat(Concatenation(D)) = A.dim - 1);
Print("  => the Nichols ideal is generated by the eight relations: B(V) = T(V)/I has dimension 64.\n");

#############################################################################
##  [cell 116, markdown]
##
## ## 11. Matrices of left multiplication in an arbitrary basis
##
## `LeftMat(A, x, basis)` returns the matrix of $y\mapsto x\,y$ in the basis `basis` (a list of 64 polynomials in GBNP format),
## with the column convention of §4. It works as follows: if $P$ is the change-of-basis matrix of `basis`, the coordinates of
## $x\,e_j$ in the normal monomials are `NormalCoords(A, x*e_j)`, and multiplying by $P^{-1}$ converts them to coordinates in `basis`; the entries are put in lowest terms by `SQG_CancelMat`.
## (`SQG_ShowNonzero(M)`, §6, prints only the nonzero entries `(row,column) = value`: for these sparse matrices that is the most readable output.)
#############################################################################

# --- [cell 117, code] ---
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

#############################################################################
##  [cell 118, markdown]
##
## ## 12. Matrices of $x_1$, $x_2$, $x_3$ and of the six root vectors in the PBW basis (generic parameters)
##
## Rows/columns are indexed by the 64 PBW elements $e_1,\dots,e_{64}$ of §4. The entries are elements of $\mathbb Q(q_{12},q_{23},q_{13})$ (here they turn out to be Laurent polynomials: no pole at nonzero values of the parameters).
#############################################################################

# --- [cell 119, code] ---
L := List([1..n], i -> LeftMat(A, SQG_Gen(i), pbw));;

# --- [cell 120, code] ---
SQG_NumNonzero := M -> Number(Concatenation(M), z -> not IsZero(z));;
Print("  nonzero entries of L_x1, L_x2, L_x3 (each matrix is 64 x 64): ", List(L, SQG_NumNonzero), "\n");
Verify("every entry of L_x1, L_x2, L_x3 is a Laurent polynomial in q12, q23, q13 (no poles at nonzero values)",
       ForAll(L, M -> ForAll(Concatenation(M), SQG_IsLaurent)));

#############################################################################
##  [cell 121, markdown]
##
## $L_{x_3}$ (left multiplication by $x_3$) has $32$ nonzero entries, all equal to $1$: $x_3$ is already at the left of every PBW word, so $x_3e=e'$ if $e$ has no $x_3$ and $x_3e=0$ otherwise.
#############################################################################

# --- [cell 122, code] ---
Print("\nNonzero entries of L_x3 (left multiplication by x3; all of them are equal to 1):\n");
SQG_ShowNonzero(L[3]);

# --- [cell 123, code] ---
Print("\nNonzero entries of L_x2 (left multiplication by x2):\n");
SQG_ShowNonzero(L[2]);

# --- [cell 124, code] ---
Verify("every nonzero entry of L_x2 is one of 1, q23, -q23, -q23^2",
       ForAll(Filtered(Concatenation(L[2]), z -> not IsZero(z)), z -> ForAny([ 1, q23, -q23, -q23^2 ], s -> IsZero(z - s))));

#############################################################################
##  [cell 125, markdown]
##
## For $L_{x_1}$ only the entries different from $1$ are listed (there are 64 nonzero entries in total): $x_1$ has to cross every other factor of the PBW word, and the rules 3 and 4 of §3 branch.
#############################################################################

# --- [cell 126, code] ---
# For L_x1 only the entries different from 1 are listed (there are 64 nonzero entries in total).
Print("\nEntries of L_x1 different from 0 and 1:\n");
SQG_ShowNonzero(List(L[1], row -> List(row, function(z) if IsOne(z) then return 0; fi; return z; end)));

#############################################################################
##  [cell 127, markdown]
##
## The matrices of the six root vectors $x_1,x_{12},x_{123},x_2,x_{23},x_3$ are the braided commutators of the $L_{x_i}$ (the root-vector polynomials of §8 evaluated with `SQG_EvalPoly`);
## the cell checks that for $x_{12},x_{23},x_{123}$ they agree with `LeftMat` applied to the root-vector polynomials.
#############################################################################

# --- [cell 128, code] ---
# Matrices of the six root vectors (convex order): the root-vector polynomials evaluated on the three generators.
Lroot := List(roots, p -> SQG_EvalPoly(p, L));;
Verify("L_{x12}, L_{x23}, L_{x123} (braided commutators of the L_i) = LeftMat of the root-vector polynomials",
       ForAll([2,3,5], k -> IsZero(Lroot[k] - LeftMat(A, roots[k], pbw))));

# --- [cell 129, code] ---
# Every nonzero entry of the six root matrices is a single term: an integer times a Laurent monomial in q12, q23, q13.
SQG_IsLaurentTerm := function(f)
    if not IsRationalFunction(f) then
        return true;
    fi;
    return Length(ExtRepPolynomialRatFun(NumeratorOfRationalFunction(f))) = 2
       and Length(ExtRepPolynomialRatFun(DenominatorOfRationalFunction(f))) = 2;
end;;

# --- [cell 130, code] ---
Print("  nonzero entries of the six root matrices: ", List(Lroot, SQG_NumNonzero), "\n");
Verify("every nonzero entry of the six root matrices is an integer times a Laurent monomial",
       ForAll(Lroot, M -> ForAll(Concatenation(M), z -> IsZero(z) or SQG_IsLaurentTerm(SQG_Cancel(z)))));

#############################################################################
##  [cell 131, markdown]
##
## ## 13. Sanity checks (all identities hold in $\mathbb Q(q_{12},q_{23},q_{13})$, i.e. for every nonzero value of the parameters)
##
## * the **eight defining relations hold for the matrices** (`SQG_EvalPoly` of each relation);
## * the **fifteen commutation rules** of §3 hold for the matrices, with the coefficients $\chi$ typed by hand and compared with `SQG_Chi`;
## * the matrices respect the $\mathbb Z^3$-grading: $L_{x_\beta}$ raises the degree by $\beta$;
## * the top element $x_3x_{23}x_2x_{123}x_{12}x_1$ acts as the matrix unit $E_{64,1}$ (it sends $1$ to the top element and kills everything else).
#############################################################################

# --- [cell 132, code] ---
# The eight defining relations, evaluated on the matrices.
relMats := List(rels, r -> SQG_EvalPoly(r, L));;
for k in [1..Length(relMats)] do
    Verify(Concatenation("relation ", String(k), " (multidegree ", String(SQG_RelationDegree(rels[k], n)), ") holds for the matrices"),
           IsZero(relMats[k]));
od;

#############################################################################
##  [cell 133, markdown]
##
## **The fifteen rules.** Each rule is $x_{\gamma_a}x_{\gamma_b}=\chi\,x_{\gamma_b}x_{\gamma_a}+\sum_k c_k\,x_{\gamma_{w_{k1}}}x_{\gamma_{w_{k2}}}\cdots$ for $a<b$ in the convex order $(x_1,x_{12},x_{123},x_2,x_{23},x_3)=(\gamma_1,\dots,\gamma_6)$.
## The cell stores them as data: for each pair `a`, `b`, the coefficient `chi` and the list `corr` of corrections `[ coefficient, word ]`, where `word` lists the indices of the root vectors of the correction (for instance `[4,3]` is $x_2x_{123}$).
#############################################################################

# --- [cell 134, code] ---
# The fifteen commutation rules of section 3 (typed by hand), numbered as in the table there.
ruleList := [
  rec( a := 1, b := 2, chi := -q12,         corr := [ ] ),                    #  1: x1 x12   = -q12 x12 x1
  rec( a := 1, b := 3, chi := -q12*q13,     corr := [ ] ),                    #  2: x1 x123  = -q12 q13 x123 x1
  rec( a := 1, b := 4, chi := q12,          corr := [ [ 1, [2] ] ] ),         #  3: x1 x2    = q12 x2 x1 + x12
  rec( a := 1, b := 5, chi := q12*q13,      corr := [ [ 1, [3] ] ] ),         #  4: x1 x23   = q12 q13 x23 x1 + x123
  rec( a := 1, b := 6, chi := q13,          corr := [ ] ),                    #  5: x1 x3    = q13 x3 x1
  rec( a := 2, b := 3, chi := -q13*q23,     corr := [ ] ),                    #  6: x12 x123 = -q13 q23 x123 x12
  rec( a := 2, b := 4, chi := -q12,         corr := [ ] ),                    #  7: x12 x2   = -q12 x2 x12
  rec( a := 2, b := 5, chi := -q12*q13*q23, corr := [ [ -2*q12, [4,3] ] ] ),  #  8: x12 x23  = -q12 q13 q23 x23 x12 - 2 q12 x2 x123
  rec( a := 2, b := 6, chi := q13*q23,      corr := [ [ 1, [3] ] ] ),         #  9: x12 x3   = q13 q23 x3 x12 + x123
  rec( a := 3, b := 4, chi := q12/q23,      corr := [ ] ),                    # 10: x123 x2  = (q12/q23) x2 x123
  rec( a := 3, b := 5, chi := -q12*q13,     corr := [ ] ),                    # 11: x123 x23 = -q12 q13 x23 x123
  rec( a := 3, b := 6, chi := -q13*q23,     corr := [ ] ),                    # 12: x123 x3  = -q13 q23 x3 x123
  rec( a := 4, b := 5, chi := -q23,         corr := [ ] ),                    # 13: x2 x23   = -q23 x23 x2
  rec( a := 4, b := 6, chi := q23,          corr := [ [ 1, [5] ] ] ),         # 14: x2 x3    = q23 x3 x2 + x23
  rec( a := 5, b := 6, chi := -q23,         corr := [ ] )                     # 15: x23 x3   = -q23 x3 x23
];;

# --- [cell 135, code] ---
# The matrix of the right-hand side correction of a rule: sum of  coefficient * (product of the root matrices of the word).
SQG_RuleCorrection := function(r, Lroot, zeroMat)
    local M, c;
    M := zeroMat;
    for c in r.corr do
        M := M + c[1] * Product(List(c[2], k -> Lroot[k]));
    od;
    return M;
end;;

# --- [cell 136, code] ---
for t in [1..Length(ruleList)] do
    r := ruleList[t];
    Verify(Concatenation("rule ", String(t), ": chi typed by hand = SQG_Chi(", rootNames[r.a], ", ", rootNames[r.b], ")"),
           IsZero(r.chi - SQG_Chi(qm, rdeg[r.a], rdeg[r.b])));
od;

# --- [cell 137, code] ---
zeroMat := NullMat(64, 64) * One(q12);;
for t in [1..Length(ruleList)] do
    r := ruleList[t];
    Verify(Concatenation("rule ", String(t), ": L_", rootNames[r.a], " L_", rootNames[r.b], " = chi L_", rootNames[r.b], " L_", rootNames[r.a], " + corrections"),
           IsZero(Lroot[r.a] * Lroot[r.b] - r.chi * Lroot[r.b] * Lroot[r.a] - SQG_RuleCorrection(r, Lroot, zeroMat)));
od;

# --- [cell 138, code] ---
Verify("a correction appears in exactly five of the fifteen rules (3, 4, 8, 9, 14)",
       Filtered([1..15], t -> ruleList[t].corr <> [ ]) = [ 3, 4, 8, 9, 14 ]);

# --- [cell 139, code] ---
# Grading.
for k in [1..6] do
    Verify(Concatenation("L_", rootNames[k], " has degree ", String(rdeg[k])), SQG_GradedOK(Lroot[k], rdeg[k], degs));
od;

#############################################################################
##  [cell 140, markdown]
##
## **The top element.** The product $r_6r_5\cdots r_1$ of the root vectors in decreasing convex order, `Product(Reversed(r))`, is the PBW element of exponents $(1,\dots,1)$; for the matrices it is $x_3x_{23}x_2x_{123}x_{12}x_1$.
#############################################################################

# --- [cell 141, code] ---
# The top element (degree 10) acts as E_{64,1}.
Ltop := Product(Reversed(Lroot));;
E64  := NullMat(64, 64) * One(q12);;  E64[64][1] := One(q12);;
Verify("L_{x3 x23 x2 x123 x12 x1} = E_{64,1}", IsZero(Ltop - E64));

#############################################################################
##  [cell 142, markdown]
##
## ## 14. The matrices from the commutation rules alone, and the regular representation
##
## The fifteen rules of §3 are all that is needed to compute a product $x_k\cdot e_j$ in the PBW basis **by hand**: move $x_k$ to the right through the factors of the PBW word, one rule at a time;
## every exchange multiplies by a $\chi$ and may leave a correction term; a repeated root vector gives $0$ because $x_\beta^2=0$. This is the rank-3 analogue of the closed formulas of the rank-2 notebook (there the three matrices have six or four entries and are typed by hand).
## Here the hand procedure is programmed: `SQG_Straighten(w, T)` rewrites a word of root indices as a combination of decreasing words (PBW elements) using only the table `T` of rules (it never calls GBNP, and it does not use the Gröbner basis),
## `SQG_Collect` adds like terms, and `SQG_LeftMatByRules(k, T, exps, one)` assembles the matrix of $x_{\gamma_k}\cdot$ column by column. If the rules of §3 are right, these matrices must coincide with the ones computed with the Gröbner basis in §12.
#############################################################################

# --- [cell 143, code] ---
# Lookup table of the rules:  T[a][b] is the rule for the pair a < b (fail if there is none).
SQG_RuleTable := function(ruleList, nroots)
    local T, r;
    T := List([1..nroots], a -> List([1..nroots], b -> fail));
    for r in ruleList do
        T[r.a][r.b] := r;
    od;
    return T;
end;;

# --- [cell 144, code] ---
# Rewrite a word of root indices (a product of root vectors, left to right) as a list of terms [ coefficient, exponent vector ],
# using only the rules x_a x_b = chi x_b x_a + corrections (a < b) and x_a x_a = 0.  Decreasing words are the PBW elements.
SQG_Straighten := function(w, T)
    local k, i, j, res, part, c, e, m;
    for k in [1..Length(w) - 1] do
        if w[k] <= w[k+1] then
            if w[k] = w[k+1] then
                return [ ];                                           # x_a^2 = 0
            fi;
            i := w[k];
            j := w[k+1];
            res := [ ];
            part := SQG_Straighten(Concatenation(w{[1..k-1]}, [ j, i ], w{[k+2..Length(w)]}), T);
            Append(res, List(part, t -> [ T[i][j].chi * t[1], t[2] ]));          # the exchange
            for c in T[i][j].corr do
                part := SQG_Straighten(Concatenation(w{[1..k-1]}, c[2], w{[k+2..Length(w)]}), T);
                Append(res, List(part, t -> [ c[1] * t[1], t[2] ]));            # a correction term
            od;
            return res;
        fi;
    od;
    e := ListWithIdenticalEntries(Maximum(Concatenation(w, [ 1 ])), 0);     # the word is decreasing: its exponent vector
    for m in w do
        e[m] := 1;
    od;
    return [ [ One(T[1][2].chi), e ] ];
end;;

# --- [cell 145, code] ---
# Add like terms.  The exponent vectors are padded to the number of roots.
SQG_Collect := function(terms, nroots)
    local exps, cfs, t, e, p;
    exps := [ ];
    cfs  := [ ];
    for t in terms do
        e := ListWithIdenticalEntries(nroots, 0);
        e{[1..Length(t[2])]} := t[2];
        p := Position(exps, e);
        if p = fail then
            Add(exps, e);
            Add(cfs, t[1]);
        else
            cfs[p] := cfs[p] + t[1];
        fi;
    od;
    return List([1..Length(exps)], i -> [ cfs[i], exps[i] ]);
end;;

# --- [cell 146, code] ---
# The matrix of  e -> x_{gamma_k} * e  in the PBW basis with exponent vectors exps (all heights are 2: the word of e lists the roots with exponent 1, decreasingly).
SQG_LeftMatByRules := function(k, T, exps, one)
    local nr, M, j, w, t;
    nr := Length(exps[1]);
    M  := NullMat(Length(exps), Length(exps)) * one;
    for j in [1..Length(exps)] do
        w := Concatenation([ k ], Filtered(Reversed([1..nr]), m -> exps[j][m] = 1));
        for t in SQG_Collect(SQG_Straighten(w, T), nr) do
            M[Position(exps, t[2])][j] := t[1] * one;
        od;
    od;
    return M;
end;;

# --- [cell 147, code] ---
ruleTable := SQG_RuleTable(ruleList, 6);;
Lrules := List([1, 4, 6], k -> SQG_LeftMatByRules(k, ruleTable, pbwExps, One(q12)));;

# --- [cell 148, code] ---
Verify("L_x1 built from the rules alone = L_x1 computed with the Groebner basis", IsZero(SQG_CancelMat(Lrules[1] - L[1])));
Verify("L_x2 built from the rules alone = L_x2 computed with the Groebner basis", IsZero(SQG_CancelMat(Lrules[2] - L[2])));
Verify("L_x3 built from the rules alone = L_x3 computed with the Groebner basis", IsZero(SQG_CancelMat(Lrules[3] - L[3])));

#############################################################################
##  [cell 149, markdown]
##
## **A column by hand.** For instance $x_1\cdot x_3x_2=q_{13}\,x_3x_1x_2=q_{13}\,x_3\,(q_{12}\,x_2x_1+x_{12})=q_{12}q_{13}\,x_3x_2x_1+q_{13}\,x_3x_{12}$ (rules 5 and 3): the column of $x_3x_2$ in $L_{x_1}$ has two nonzero entries. The cell prints that column.
#############################################################################

# --- [cell 150, code] ---
j := Position(pbwNames, "x3x2");;
Print("  column ", j, " of L_x1 (the product x1 * x3x2):\n");
for i in [1..64] do
    if not IsZero(L[1][i][j]) then
        Print("    ", pbwNames[i], "  with coefficient  ", L[1][i][j], "\n");
    fi;
od;

#############################################################################
##  [cell 151, markdown]
##
## ### The regular representation
##
## Since $e_j=e_j\cdot 1$, the first column of $L_{e_i}$ is the coordinate vector of $e_i$ itself. Therefore the map $x\mapsto L_x$ from
## $\mathcal B(V)$ to $\mathrm{Mat}_{64}(\mathbb Q(q_{12},q_{23},q_{13}))$ is injective (the regular representation is **faithful**), and it is an algebra homomorphism
## because multiplication is associative. The PBW element $e_i$ is obtained from $e_1=1$ by applying the root matrices (`SQG_ApplyPBW`, the rightmost factor $x_1$ first); the cell verifies this for the whole PBW basis.
#############################################################################

# --- [cell 152, code] ---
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

# --- [cell 153, code] ---
Verify("L_{e_i} e_1 = e_i for the 64 PBW elements (the regular representation is faithful)",
       ForAll([1..64], i -> IsZero(SQG_ApplyPBW(pbwExps[i], Lroot) - IdentityMat(64)[i] * One(q12))));

#############################################################################
##  [cell 154, markdown]
##
## ## 15. Plugging in values of the parameters
##
## When a numerical value is needed there are two equivalent ways; the cells below do both and check that they agree.
##
## 1. **Specialize the generic matrices.** `SQG_SpecializeAt(M, indets, vals)` substitutes `vals` for the indeterminates `indets` in every entry. It is instantaneous. A zero numerator gives `0`; if a denominator
##    vanishes, GAP's unreduced multivariate fractions are first simplified with a gcd, and a true pole is reported as an error.
## 2. **Recompute from scratch at the values.** `RunPipeline(qv, exps)` runs relations → Gröbner basis → PBW matrices over $\mathbb Q$ with the numerical braiding matrix `qv`.
##    It is slower but needs no theory about specialization: it is an independent check.
#############################################################################

#############################################################################
##  [cell 155, markdown]
##
## Both work for any nonzero rational values; for roots of unity (e.g. $q_{12}$ a primitive cube root) use elements of `CF(3)` (`E(3)`) and the same code applies.
#############################################################################

# --- [cell 156, code] ---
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

# --- [cell 157, code] ---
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

# --- [cell 158, code] ---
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
##  [cell 159, markdown]
##
## ## 16. Using another basis (change of basis)
##
## To get the matrices in a different basis, build a list of 64 polynomials (GBNP format) and call `LeftMat`.
## Two examples: the basis of **normal monomials** (the change-of-basis matrix is the identity) and the PBW basis in the **other** order, $x_1^{e_1}x_{12}^{e_2}x_{123}^{e_3}x_2^{e_4}x_{23}^{e_5}x_3^{e_6}$ (increasing convex order).
##
## If $C$ is the matrix with $e'_i=\sum_j C_{ij}\,e_j$ (rows = coordinates of the new basis in the old one) and $T=C^{\mathsf T}$, then
## $$L'_x=T^{-1}\,L_x\,T .$$
## The cells check this similarity formula, so you can move matrices between bases without recomputing them.
#############################################################################

# --- [cell 160, code] ---
# The basis of normal monomials itself.
Bpolys := List(A.B, m -> [ [ m ], [ 1 ] ]);;
LB := List([1..n], i -> LeftMat(A, SQG_Gen(i), Bpolys));;
Print("  nonzero entries of L_x1, L_x2, L_x3 in the normal monomials: ", List(LB, SQG_NumNonzero), "\n");
for i in [1..n] do
    Print("  entries of L_x", i, " different from 0 and 1:  ", Set(Filtered(Concatenation(LB[i]), z -> not IsZero(z) and not IsOne(z))), "\n");
od;

# --- [cell 161, code] ---
# Similarity:  L' = T^-1 L T  with  T = C^t  and  C = P' * P^-1.
Pinv := P^-1;;
CB   := CoordMat(A, Bpolys) * Pinv;;
TB   := TransposedMat(CB);;
Verify("L' = T^-1 L T in the normal monomials (x1, x2, x3)",
       ForAll([1..n], i -> IsZero(SQG_CancelMat(LB[i] - TB^-1 * L[i] * TB))));

# --- [cell 162, code] ---
# The PBW elements in increasing convex order  x1^e1 x12^e2 x123^e3 x2^e4 x23^e5 x3^e6.
SQG_PBWElementUp := function(e, roots)
    local factors, k, j;
    factors := [];
    for k in [1..Length(e)] do
        for j in [1..e[k]] do
            Add(factors, roots[k]);
        od;
    od;
    return SQG_Product(factors);
end;;

# --- [cell 163, code] ---
pbwUp := List(pbwExps, e -> SQG_PBWElementUp(e, roots));;
PUp   := CoordMat(A, pbwUp);;
Print("det P (increasing order) = ", SQG_Cancel(DeterminantMat(PUp)), "\n");
Verify("det P (increasing order) is a unit of the Laurent ring", SQG_IsLaurentUnit(DeterminantMat(PUp)));

# --- [cell 164, code] ---
LUp := List([1..n], i -> LeftMat(A, SQG_Gen(i), pbwUp));;
TUp := TransposedMat(PUp * Pinv);;
Print("  nonzero entries of L_x1, L_x2, L_x3 in the increasing PBW basis: ", List(LUp, SQG_NumNonzero), "\n");
Verify("L' = T^-1 L T in the increasing PBW basis (x1, x2, x3)",
       ForAll([1..n], i -> IsZero(SQG_CancelMat(LUp[i] - TUp^-1 * L[i] * TUp))));

#############################################################################
##  [cell 165, markdown]
##
## ## 17. The Verma module: $y_1$, $y_2$, $y_3$ and $K_i$
##
## The Verma module of weight $\beta$ is $\mathsf V(\beta)=\mathcal B(V)\otimes\Bbbk_\beta$, with basis $e_j\otimes v$ ($e_j$ the PBW basis, $v=1\otimes1$ the top vector).
##
## * $x_i$ acts by left multiplication: the matrices $L_{x_i}$ of §12 (they do not depend on $\beta$).
## * $K_i$ acts on $e\otimes v$ of $\mathbb Z^3$-degree $d=(d_1,d_2,d_3)$ by the scalar
##   $\kappa_i\prod_j(q_{ij}q_{ji})^{d_j}$, where $\kappa_i=\kappa_{i,\beta}=\chi_i(u)\lambda(g_i)$ is the scalar by which $K_i$ acts on $v$.
##   Here $q_{ii}^2=1$, $q_{12}q_{21}=q_{23}q_{32}=-1$ and $q_{13}q_{31}=1$, so
##   $K_1=\kappa_1\,\mathrm{diag}\big((-1)^{d_2}\big)$, $K_2=\kappa_2\,\mathrm{diag}\big((-1)^{d_1+d_3}\big)$ and $K_3=\kappa_3\,\mathrm{diag}\big((-1)^{d_2}\big)$.
#############################################################################

#############################################################################
##  [cell 166, markdown]
##
## * $y_i$ is determined by $y_iv=0$ and the cross relations $\;y_ix_j=q_{ji}\,x_jy_i+\delta_{i,j}(1-K_i)\;$, $\;K_ix_j=q_{ij}q_{ji}\,x_jK_i$. Unwinding them on a word $a_1\cdots a_m$:
## $$y_i(a_1\cdots a_m\,v)=\sum_{k:\ a_k=i}\Big(\prod_{l<k}q_{a_l,i}\Big)\Big(1-\kappa_i\prod_{l>k}q_{i,a_l}q_{a_l,i}\Big)\;a_1\cdots\widehat{a_k}\cdots a_m\,v .$$
##
## $\kappa_1,\kappa_2,\kappa_3$ are three **more indeterminates**: the field of coefficients is now $\mathbb Q(q_{12},q_{23},q_{13},\kappa_1,\kappa_2,\kappa_3)$, so one computation covers every weight.
## `SQG_YAction(i, p, qm, kappa)` applies the formula to a polynomial, `YMat(A, i, basis, qm, kappa)` gives the matrix of $y_i$ in `basis` (column convention of §4), and `SQG_KMatrices(qm, kappa, degs)` gives the diagonal matrices $K_i$.
#############################################################################

# --- [cell 167, code] ---
# kappa_i = scalar by which K_i acts on the top vector v: three more indeterminates.
k1 := Indeterminate(Rationals, "kappa1");;
k2 := Indeterminate(Rationals, "kappa2");;
k3 := Indeterminate(Rationals, "kappa3");;
kappa := [ k1, k2, k3 ];;

# --- [cell 168, code] ---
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

# --- [cell 169, code] ---
# Matrix of y_i on V(beta) in the given basis of B(V).
YMat := function(A, i, basis, qm, kappa)
    local Pinv;
    Pinv := CoordMat(A, basis)^-1;
    return SQG_CancelMat( TransposedMat( List(basis, e -> NormalCoords(A, SQG_YAction(i, e, qm, kappa)) * Pinv) ) );
end;;

# --- [cell 170, code] ---
# K_i: diagonal matrices, kappa_i * prod_j (q_ij q_ji)^(d_j) on the basis vector of degree d.
SQG_KMatrices := function(qm, kappa, degs)
    return List([1..Length(qm)], i -> DiagonalMat(List(degs, d ->
               kappa[i] * Product([1..Length(qm)], j -> (qm[i][j] * qm[j][i])^d[j]))));
end;;

# --- [cell 171, code] ---
Y    := List([1..n], i -> YMat(A, i, pbw, qm, kappa));;
Kmat := SQG_KMatrices(qm, kappa, degs);;

# --- [cell 172, code] ---
Print("  nonzero entries of Y_1, Y_2, Y_3: ", List(Y, SQG_NumNonzero), "\n");
Verify("K_1 = kappa1 diag((-1)^d2),  K_2 = kappa2 diag((-1)^(d1+d3)),  K_3 = kappa3 diag((-1)^d2)",
       IsZero(Kmat[1] - k1 * DiagonalMat(List(degs, d -> (-1)^d[2])))
       and IsZero(Kmat[2] - k2 * DiagonalMat(List(degs, d -> (-1)^(d[1] + d[3]))))
       and IsZero(Kmat[3] - k3 * DiagonalMat(List(degs, d -> (-1)^d[2]))));

#############################################################################
##  [cell 173, markdown]
##
## ### Checks: the module structure
##
## * $y_iv=0$: the first column of each $Y_i$ is zero;
## * `SQG_YAction` is **well defined** on $\mathcal B(V)$: it sends every element of the Gröbner basis (the relations) to $0$ modulo the ideal;
## * the cross relations hold **as matrices**: $Y_iL_{x_j}-q_{ji}L_{x_j}Y_i=\delta_{i,j}(1-K_i)$ and $K_iL_{x_j}=q_{ij}q_{ji}L_{x_j}K_i$. (Together with $y_iv=0$ they determine the action on all of $\mathsf V(\beta)$.)
## * $Y_i$ lowers the $\mathbb Z^3$-degree by $\varepsilon_i$, and $Y_i^2=0$.
#############################################################################

# --- [cell 174, code] ---
Verify("y_i v = 0 (the first column of Y_i is zero)", ForAll(Y, M -> ForAll(M, row -> IsZero(row[1]))));
Verify("y_i is well defined: it maps the relations (Groebner basis) to 0",
       ForAll(A.GB, g -> ForAll([1..n], i -> IsZero(NormalCoords(A, SQG_YAction(i, g, qm, kappa))))));

# --- [cell 175, code] ---
# Kronecker delta, and the identity matrix.
Kd  := function(i, j) if i = j then return 1; fi; return 0; end;;

# --- [cell 176, code] ---
IdN := IdentityMat(64) * One(q12);;

# --- [cell 177, code] ---
for i in [1..n] do
    for j in [1..n] do
        Verify(Concatenation("y", String(i), " x", String(j), " - q", String(j), String(i),
                             " x", String(j), " y", String(i), " = delta (1 - K", String(i), ")"),
               IsZero(Y[i] * L[j] - qm[j][i] * L[j] * Y[i] - Kd(i, j) * (IdN - Kmat[i])));
    od;
od;

# --- [cell 178, code] ---
Verify("K_i x_j = q_ij q_ji x_j K_i  for all i, j",
       ForAll(Cartesian([1..n], [1..n]), ij -> IsZero(Kmat[ij[1]] * L[ij[2]] - qm[ij[1]][ij[2]] * qm[ij[2]][ij[1]] * L[ij[2]] * Kmat[ij[1]])));

# --- [cell 179, code] ---
for i in [1..n] do
    Verify(Concatenation("Y", String(i), " has degree -e", String(i), " and Y", String(i), "^2 = 0"),
           SQG_GradedOK(Y[i], -IdentityMat(n)[i], degs) and IsZero(Y[i]^2));
od;

#############################################################################
##  [cell 180, markdown]
##
## ### The table: how $y_i$ and $K_i$ pass a root vector
##
## The cross relations of the generators give, by the same computation as for the lemma of rank 2, a rule for each pair ($y_i$, root vector $x_\gamma$). It is the analogue of the table of the fifteen rules of §13, and it is **what makes $c(\beta)$ computable by hand** (§18):
## $$y_i\,x_\gamma=\chi(\gamma,\alpha_i)\;x_\gamma\,y_i+\text{correction},\qquad \chi(\gamma,\alpha_i)=\prod_a q_{a,i}^{\,b_a}\quad(\gamma=b_1\alpha_1+b_2\alpha_2+b_3\alpha_3).$$
## The correction is $0$ unless the letter $i$ occurs in $x_\gamma$ and $x_\gamma$ is not a ``pure'' root vector: there are nine nonzero corrections among the $18$ pairs (the three simple pairs $y_ix_i=-x_iy_i+1-K_i$, and six more with $x_{12},x_{123},x_{23}$).
## A correction has the form $c\,x_w$ or $c\,x_wK_k$ (a product $x_w$ of root vectors, on the left of $K_k$); applied to the top vector $v$ it gives $K_kv=\kappa_kv$, so $y_i(x_\gamma v)$ is read off the table directly.
## $K_i$ passes a root vector with a sign: $K_ix_\gamma=\varepsilon\,x_\gamma K_i$, $\varepsilon=\prod_a(q_{ia}q_{ai})^{b_a}=\pm1$.
#############################################################################

#############################################################################
##  [cell 181, markdown]
##
## The cells store the table as data: `yRules` has, for each pair, the factor `chi` (typed by hand) and the list `corr` of corrections `[ coefficient, word, k ]`, where `word` lists the indices of the root vectors (`[ ]` is the identity, `[4]` is $x_2$) and `k` is the index of the matrix $K_k$ on the right (`0` means none).
## Root vectors are numbered as in §8: $(x_1,x_{12},x_{123},x_2,x_{23},x_3)=(1,\dots,6)$.
#############################################################################

# --- [cell 182, code] ---
# The 18 rules  y_i x_g = chi x_g y_i + corrections  (typed by hand).  Each correction is [ coefficient, word, k ]:
# coefficient * (product of the root vectors of the word) * K_k   (k = 0: no K_k).   Root vectors: 1=x1, 2=x12, 3=x123, 4=x2, 5=x23, 6=x3.
yRules := [
  rec( i := 1, g := 1, chi := -1,          corr := [ [ 1, [ ], 0 ], [ -1, [ ], 1 ] ] ),   # y1 x1   = -x1 y1 + 1 - K1
  rec( i := 1, g := 2, chi := 1/q12,       corr := [ [ 2, [4], 0 ] ] ),                   # y1 x12  = q12^-1 x12 y1 + 2 x2
  rec( i := 1, g := 3, chi := 1/(q12*q13), corr := [ [ 2, [5], 0 ] ] ),                   # y1 x123 = (q12 q13)^-1 x123 y1 + 2 x23
  rec( i := 1, g := 4, chi := -1/q12,      corr := [ ] ),                                 # y1 x2   = -q12^-1 x2 y1
  rec( i := 1, g := 5, chi := -1/(q12*q13), corr := [ ] ),                                # y1 x23  = -(q12 q13)^-1 x23 y1
  rec( i := 1, g := 6, chi := 1/q13,       corr := [ ] ),                                 # y1 x3   = q13^-1 x3 y1
  rec( i := 2, g := 1, chi := q12,         corr := [ ] ),                                 # y2 x1   = q12 x1 y2
  rec( i := 2, g := 2, chi := -q12,        corr := [ [ -2*q12, [1], 2 ] ] ),              # y2 x12  = -q12 x12 y2 - 2 q12 x1 K2
  rec( i := 2, g := 3, chi := q12/q23,     corr := [ ] ),                                 # y2 x123 = q12 q23^-1 x123 y2
  rec( i := 2, g := 4, chi := -1,          corr := [ [ 1, [ ], 0 ], [ -1, [ ], 2 ] ] ),   # y2 x2   = -x2 y2 + 1 - K2
  rec( i := 2, g := 5, chi := 1/q23,       corr := [ [ 2, [6], 0 ] ] ),                   # y2 x23  = q23^-1 x23 y2 + 2 x3
  rec( i := 2, g := 6, chi := -1/q23,      corr := [ ] ),                                 # y2 x3   = -q23^-1 x3 y2
  rec( i := 3, g := 1, chi := q13,         corr := [ ] ),                                 # y3 x1   = q13 x1 y3
  rec( i := 3, g := 2, chi := q13*q23,     corr := [ ] ),                                 # y3 x12  = q13 q23 x12 y3
  rec( i := 3, g := 3, chi := -q13*q23,    corr := [ [ -2*q13*q23, [2], 3 ] ] ),          # y3 x123 = -q13 q23 x123 y3 - 2 q13 q23 x12 K3
  rec( i := 3, g := 4, chi := q23,         corr := [ ] ),                                 # y3 x2   = q23 x2 y3
  rec( i := 3, g := 5, chi := -q23,        corr := [ [ -2*q23, [4], 3 ] ] ),              # y3 x23  = -q23 x23 y3 - 2 q23 x2 K3
  rec( i := 3, g := 6, chi := -1,          corr := [ [ 1, [ ], 0 ], [ -1, [ ], 3 ] ] )    # y3 x3   = -x3 y3 + 1 - K3
];; 

# --- [cell 183, code] ---
# The matrix of the right-hand side correction of a rule: sum of  coefficient * (product of the root matrices of the word) * K_k.
SQG_YRuleCorrection := function(r, Lroot, Kmat, idMat)
    local M, c, X;
    M := 0 * idMat;
    for c in r.corr do
        if c[2] = [ ] then
            X := idMat;
        else
            X := Product(List(c[2], k -> Lroot[k]));
        fi;
        if c[3] > 0 then
            X := X * Kmat[c[3]];
        fi;
        M := M + c[1] * X;
    od;
    return M;
end;;

# --- [cell 184, code] ---
for r in yRules do
    Verify(Concatenation("y", String(r.i), " x_g=", String(r.g), ": chi typed by hand = SQG_Chi(", rootNames[r.g], ", alpha_", String(r.i), ")"),
           IsZero(r.chi - SQG_Chi(qm, rdeg[r.g], IdentityMat(n)[r.i])));
od;
Verify("a correction appears in exactly nine of the eighteen rules (y1: x1, x12, x123;  y2: x12, x2, x23;  y3: x123, x23, x3)",
       Filtered([1..18], t -> yRules[t].corr <> [ ]) = [ 1, 2, 3, 8, 10, 11, 15, 17, 18 ]);

# --- [cell 185, code] ---
for r in yRules do
    Verify(Concatenation("y", String(r.i), " L_", rootNames[r.g], " = chi L_", rootNames[r.g], " y", String(r.i), " + corrections  (matrices)"),
           IsZero(Y[r.i] * Lroot[r.g] - r.chi * Lroot[r.g] * Y[r.i] - SQG_YRuleCorrection(r, Lroot, Kmat, IdN)));
od;

# --- [cell 186, code] ---
# K_i x_g = epsilon x_g K_i  (typed by hand: epsilon[i][g] = prod_a (q_ia q_ai)^(b_a)).
kSigns := [ [  1, -1, -1, -1, -1,  1 ],        # K1: (-1)^(b2)
            [ -1, -1,  1,  1, -1, -1 ],        # K2: (-1)^(b1+b3)
            [  1, -1, -1, -1, -1,  1 ] ];;     # K3: (-1)^(b2)
Verify("K_i x_g = epsilon x_g K_i for the three K_i and the six root vectors (matrices)",
       ForAll(Cartesian([1..n], [1..6]), ig -> IsZero(Kmat[ig[1]] * Lroot[ig[2]] - kSigns[ig[1]][ig[2]] * Lroot[ig[2]] * Kmat[ig[1]])));

# --- [cell 187, code] ---
# The value of y_i on x_g v (v = first basis vector):  
# nonzero in nine cases, typed by hand as 
#         [ i, g, coefficient,       word ]    meaning  coefficient * x_word v.
yOnV := [ [ 1, 1, 1 - k1,            [ ]  ],   # y1 x1 v   = (1 - kappa1) v
          [ 1, 2, 2,                 [4]  ],   # y1 x12 v  = 2 x2 v
          [ 1, 3, 2,                 [5]  ],   # y1 x123 v = 2 x23 v
          [ 2, 2, -2*q12*k2,         [1]  ],   # y2 x12 v  = -2 q12 kappa2 x1 v
          [ 2, 4, 1 - k2,            [ ]  ],   # y2 x2 v   = (1 - kappa2) v
          [ 2, 5, 2,                 [6]  ],   # y2 x23 v  = 2 x3 v
          [ 3, 3, -2*q13*q23*k3,     [2]  ],   # y3 x123 v = -2 q13 q23 kappa3 x12 v
          [ 3, 5, -2*q23*k3,         [4]  ],   # y3 x23 v  = -2 q23 kappa3 x2 v
          [ 3, 6, 1 - k3,            [ ]  ]    # y3 x3 v   = (1 - kappa3) v
];;

# --- [cell 188, code] ---
e1 := IdentityMat(64)[1] * One(q12);;

# --- [cell 189, code] ---
Verify("y_i x_g v is the typed value in the nine nonzero cases and zero in the other nine",
       ForAll(Cartesian([1..n], [1..6]), ig ->
              IsZero(Y[ig[1]] * (Lroot[ig[2]] * e1)
                     - Sum(Filtered(yOnV, t -> t{[1,2]} = ig), t -> t[3] * (Product(List(t[4], k -> Lroot[k]), IdN) * e1)))));

#############################################################################
##  [cell 190, markdown]
##
## ## 18. The top vector: $y_{\mathrm{top}}x_{\mathrm{top}}$ and the weights where it vanishes
##
## With $x_{\mathrm{top}}=x_3x_{23}x_2x_{123}x_{12}x_1$ (the element of degree 10, §13) and $y_{\mathrm{top}}=y_3y_{23}y_2y_{123}y_{12}y_1$, where the root vectors $y_\beta$ are built from $y_1,y_2,y_3$ with the **same** braided commutators
## ($y_{12}=y_1y_2-q_{12}\,y_2y_1$, $y_{23}=y_2y_3-q_{23}\,y_3y_2$, $y_{123}=y_1y_{23}-q_{12}q_{13}\,y_{23}y_1$),
## $$y_{\mathrm{top}}\,x_{\mathrm{top}}\,v=c(\beta)\,v,\qquad c(\beta)\in\mathbb Q(q_{12},q_{23},q_{13},\kappa_1,\kappa_2,\kappa_3).$$
## In matrix terms $Y_{\mathrm{top}}X_{\mathrm{top}}=c\,E_{1,1}$, because $X_{\mathrm{top}}=E_{64,1}$ and $Y_{\mathrm{top}}$ sends $e_{64}$ to $c\,e_1$ and everything else to $0$.
## The cells check that each $Y_\beta^2=0$, that $Y_{\mathrm{top}}$ has a single nonzero entry, and compute $c$.
#############################################################################

# --- [cell 191, code] ---
# The y-root vectors: the same braided commutators as for the x's (the root-vector polynomials evaluated on the matrices Y_i).
Yroot := List(roots, p -> SQG_EvalPoly(p, Y));;
rootNamesY := [ "Y1", "Y12", "Y123", "Y2", "Y23", "Y3" ];;
for k in [1..6] do
    Verify(Concatenation(rootNamesY[k], "^2 = 0"), IsZero(Yroot[k]^2));
od;

# --- [cell 192, code] ---
Ytop := Product(Reversed(Yroot));;
Verify("the only nonzero entry of Y_top is (1,64)",
       Filtered(Cartesian([1..64], [1..64]), ij -> not IsZero(Ytop[ij[1]][ij[2]])) = [ [1,64] ]);

# --- [cell 193, code] ---
Xtop := Ltop;;                          # = E_{64,1}
cc   := SQG_Cancel(Ytop[1][64]);;       # the scalar c(beta):  Y_top X_top = c E_{1,1}
E11  := NullMat(64, 64) * One(q12);;  E11[1][1] := One(q12);;
Verify("Y_top X_top = c * E_{1,1}", IsZero(Ytop * Xtop - cc * E11));

#############################################################################
##  [cell 194, markdown]
##
## ### The six steps: one factor for each positive root
##
## Apply $y_{\mathrm{top}}$ to $x_{\mathrm{top}}v$ from right to left, one root vector at a time, and let $w_j$ be the vector with the first $j$ factors of $x_{\mathrm{top}}$ left (counting from $x_3$):
## $w_6=x_{\mathrm{top}}v,\ w_5=x_3x_{23}x_2x_{123}x_{12}v,\ w_4=x_3x_{23}x_2x_{123}v,\ w_3=x_3x_{23}x_2v,\ w_2=x_3x_{23}v,\ w_1=x_3v,\ w_0=v$:
## $$w_6\xrightarrow{\,y_1\,}w_5\xrightarrow{\,y_{12}\,}w_4\xrightarrow{\,y_{123}\,}w_3\xrightarrow{\,y_2\,}w_2\xrightarrow{\,y_{23}\,}w_1\xrightarrow{\,y_3\,}w_0 .$$
## Each arrow is a **scalar**: the weight spaces of these vectors are one-dimensional. The scalars $s_1,\dots,s_6$ are computed by applying the matrices $Y_\beta$ one at a time; by hand they come from the cross rules of the report. They are
#############################################################################

#############################################################################
##  [cell 195, markdown]
##
## $$
## \def\arraystretch{1.5}
## \begin{array}{cccc}
## \hline
## \textbf{step} & \textbf{operator} & \textbf{scalar}\ s_j & \textbf{root} \\
## \hline
## 1 & y_1 & q_{12}^{-4}q_{13}^{-3}\,(1-\kappa_1) & \alpha_1 \\
## 2 & y_{12} & 2\,q_{12}^{-1}q_{23}^{-3}q_{13}^{-3}\,(1+\kappa_1\kappa_2) & \alpha_1+\alpha_2 \\
## 3 & y_{123} & 4\,q_{12}^{-1}q_{23}\,q_{13}^{-1}\,(1-\kappa_1\kappa_2\kappa_3) & \alpha_1+\alpha_2+\alpha_3 \\
## 4 & y_2 & -\,q_{23}^{-2}\,(1-\kappa_2) & \alpha_2 \\
## 5 & y_{23} & 2\,(1+\kappa_2\kappa_3) & \alpha_2+\alpha_3 \\
## 6 & y_3 & 1-\kappa_3 & \alpha_3 \\
## \hline
## \end{array}
## $$
##
## and $c(\beta)=s_1s_2s_3s_4s_5s_6$. (In rank 2 the same chain has three steps and gives the three factors of $c(\beta)$.)
#############################################################################

# --- [cell 196, code] ---
# The chain w_6 -> w_5 -> ... -> w_0 as exponent vectors of PBW elements, and as unit vectors of the Verma module.
chainExps := [ 
               [ 1, 1, 1, 1, 1, 1 ],
               [ 0, 1, 1, 1, 1, 1 ],
               [ 0, 0, 1, 1, 1, 1 ],
               [ 0, 0, 0, 1, 1, 1 ],
               [ 0, 0, 0, 0, 1, 1 ],
               [ 0, 0, 0, 0, 0, 1 ],
               [ 0, 0, 0, 0, 0, 0 ] 
];;
chainVec  := List(chainExps, e -> IdentityMat(64)[Position(pbwExps, e)] * One(q12));;

# --- [cell 197, code] ---
# Step j: the root matrix Yroot[j] sends the vector chainVec[j] to s_j times chainVec[j+1].
stepScalar := List([1..6], function(j)
    local img, s;
    img := Yroot[j] * chainVec[j];
    s   := img[Position(pbwExps, chainExps[j+1])];
    if not IsZero(img - s * chainVec[j+1]) then
        Error("step ", j, " does not give a multiple of the next vector");
    fi;
    return SQG_Cancel(s);
end);;

# --- [cell 198, code] ---
for j in [1..6] do
    Print("  s_", j, " = ", stepScalar[j], "\n");
od;

# --- [cell 199, code] ---
# The table above, typed by hand.
stepTable := [ q12^-4 * q13^-3 * (1 - k1),
               2 * q12^-1 * q23^-3 * q13^-3 * (1 + k1*k2),
               4 * q12^-1 * q23 * q13^-1 * (1 - k1*k2*k3),
               -q23^-2 * (1 - k2),
               2 * (1 + k2*k3),
               1 - k3 ];;
for j in [1..6] do
    Verify(Concatenation("step ", String(j), ": the scalar s_", String(j), " is the one of the table"), IsZero(stepScalar[j] - stepTable[j]));
od;
Verify("c = s_1 s_2 s_3 s_4 s_5 s_6", IsZero(cc - Product(stepScalar)));

#############################################################################
##  [cell 200, markdown]
##
## ### The closed form of $c(\beta)$
##
## GAP factors the numerator and the denominator is the monomial $q_{12}^6q_{23}^4q_{13}^7$; the result is
## $$c(\beta)=-16\,q_{12}^{-6}\,q_{23}^{-4}\,q_{13}^{-7}\;(1-\kappa_1)(1-\kappa_2)(1-\kappa_3)(1+\kappa_1\kappa_2)(1+\kappa_2\kappa_3)(1-\kappa_1\kappa_2\kappa_3).$$
## There is **one factor for each positive root** $\beta=\sum_ib_i\alpha_i$, namely the scalar of its step. In all six cases (and in rank 2, §19) the factor is $1-\kappa^{\beta}\prod_{i<j}(q_{ij}q_{ji})^{b_ib_j}$ with $\kappa^\beta=\prod_i\kappa_i^{b_i}$;
## `SQG_RootFactor(qm, kappa, b)` computes it. The constant $-16\,q_{12}^{-6}q_{23}^{-4}q_{13}^{-7}$ is a unit of the Laurent ring times $-16$, so $c(\beta)\neq0$ exactly when no factor vanishes (in characteristic $\ne2$).
## (That the pattern "one factor $1-\kappa^\beta\prod(q_{ij}q_{ji})^{b_ib_j}$ per positive root" holds in other types is an extrapolation, not something this notebook proves; for $A_3$ at $q=-1$ it is the product of the six steps above.)
#############################################################################

# --- [cell 201, code] ---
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

# --- [cell 202, code] ---
R6 := PolynomialRing(Rationals, [ q12, q23, q13, k1, k2, k3 ]);;
Print("Denominator of c: ", DenominatorOfRationalFunction(cc), "\n");
Print("Numerator of c factors as: ", Factors(R6, NumeratorOfRationalFunction(cc)), "\n");

cformula := -16 * q12^-6 * q23^-4 * q13^-7 * (1-k1) * (1-k2) * (1-k3) * (1+k1*k2) * (1+k2*k3) * (1-k1*k2*k3);;
Verify("c = -16 q12^-6 q23^-4 q13^-7 (1-k1)(1-k2)(1-k3)(1+k1k2)(1+k2k3)(1-k1k2k3)", IsZero(cc - cformula));
Verify("c = -16 q12^-6 q23^-4 q13^-7 * prod over the six roots of SQG_RootFactor",
       IsZero(cc + 16 * q12^-6 * q23^-4 * q13^-7 * Product(List(rdeg, b -> SQG_RootFactor(qm, kappa, b)))));

#############################################################################
##  [cell 203, markdown]
##
## ### Why $\mathsf V(\beta)$ is simple exactly when $c(\beta)\neq0$
##
## As in rank 2, the criterion is: *$\mathsf V(\beta)$ is simple iff $y_{\mathrm{top}}x_{\mathrm{top}}v\neq0$* (see the written notes; for the report that accompanies this notebook it is the "criterion of the top" of rank 2, with the same proof). The proof uses two facts about $\mathcal B(V)$ and the $Y_i$, and the notebook verifies both **for all parameters at once**:
##
## 1. **The product of $\mathcal B(V)$ is non-degenerate** (Frobenius): for every multidegree $d$ the pairing $\mathcal B(V)_{D-d}\times\mathcal B(V)_{d}\to\mathcal B(V)_{D}=\Bbbk\,x_{\mathrm{top}}$, with $D=(3,4,3)$, has an invertible matrix. In the PBW bases this matrix has as entries the coefficient of $e_{64}$ in $e_ie_j$,
##    i.e. the last row of $L_{e_i}$; `SQG_TopRow(e, Lroot)` computes that row by applying the root matrices to the row vector $(0,\dots,0,1)$. The determinants of the $38$ blocks are units of the Laurent ring (so the pairing is non-degenerate for every nonzero value of the parameters: a unit of the Laurent ring does not vanish at any nonzero value).
#############################################################################

#############################################################################
##  [cell 204, markdown]
##
## 2. **The $Y_i$ satisfy the same eight defining relations as the $x_i$.** Then $x_i\mapsto Y_i$ is an algebra homomorphism from $\mathcal B(V)$ to the matrices; since $\mathcal B(V)_D=\Bbbk\,x_{\mathrm{top}}$ is one-dimensional, **every** product $Y_{u_1}\cdots Y_{u_{10}}$ of multidegree $D$ is a scalar multiple of $Y_{\mathrm{top}}$.
##    So if $c(\beta)=0$ all of them kill $x_{\mathrm{top}}v$ and the submodule generated by $x_{\mathrm{top}}v$ does not contain $v$: $\mathsf V(\beta)$ is not simple. Conversely, if $c(\beta)\ne0$, non-degeneracy takes any nonzero homogeneous vector to a nonzero multiple of $x_{\mathrm{top}}v$ and then $Y_{\mathrm{top}}$ takes it to a nonzero multiple of $v$: $\mathsf V(\beta)$ is simple.
#############################################################################

# --- [cell 205, code] ---
# Fact 2: the Y root vectors satisfy the eight defining relations of B(V) (same braiding, same formulas as for the x's).
relY := List(rels, r -> SQG_EvalPoly(r, Y));;
for k in [1..Length(relY)] do
    Verify(Concatenation("relation ", String(k), " (multidegree ", String(SQG_RelationDegree(rels[k], n)), ") holds for the Y matrices"),
           IsZero(relY[k]));
od;

# --- [cell 206, code] ---
# Fact 1: the last row of L_{e_i} for every PBW element e_i  (= the coefficients of x_top in e_i * e_j, j = 1..64).
SQG_TopRow := function(e, Lroot)
    local w, k, j;
    w := ListWithIdenticalEntries(Length(Lroot[1]), Zero(Lroot[1][1][1]));
    w[Length(w)] := One(Lroot[1][1][1]);
    for k in Reversed([1..Length(e)]) do
        for j in [1..e[k]] do
            w := w * Lroot[k];
        od;
    od;
    return w;
end;;

# --- [cell 207, code] ---
Dtop    := Sum(rdeg);;
topRows := List(pbwExps, e -> SQG_TopRow(e, Lroot));;
Verify("D = (3,4,3) and the top multidegree has dimension 1", Dtop = [3,4,3] and Number(degs, d -> d = Dtop) = 1);
Verify("the last row of L_{e_64} is (1,0,...,0): x_top * 1 = x_top", IsOne(topRows[64][1]) and ForAll([2..64], j -> IsZero(topRows[64][j])));

# --- [cell 208, code] ---
# The matrix of the pairing B_{D-d} x B_d -> B_D in the PBW bases, for each of the 38 multidegrees d, and its determinant.
pairDets := List(Set(degs), function(d)
    local I1, J1;
    I1 := Filtered([1..64], i -> degs[i] = Dtop - d);
    J1 := Filtered([1..64], j -> degs[j] = d);
    return SQG_Cancel(DeterminantMat(List(I1, i -> List(J1, j -> topRows[i][j]))));
end);;
for t in [1..Length(pairDets)] do
    Print("  d = ", Set(degs)[t], "   det = ", pairDets[t], "\n");
od;

# --- [cell 209, code] ---
Verify("the pairing is non-degenerate in all 38 multidegrees: every determinant is a unit of the Laurent ring",
       Length(pairDets) = 38 and ForAll(pairDets, SQG_IsLaurentUnit));

#############################################################################
##  [cell 210, markdown]
##
## ### Weights where $c(\beta)$ vanishes, and the simple quotient
##
## $c(\beta)$ is nonzero (in characteristic $\neq2$) exactly when
## $$\kappa_1\neq1,\quad\kappa_2\neq1,\quad\kappa_3\neq1,\quad\kappa_1\kappa_2\neq-1,\quad\kappa_2\kappa_3\neq-1,\quad\kappa_1\kappa_2\kappa_3\neq1 ,$$
## and then $\mathsf V(\beta)$ is simple of dimension $64$. Otherwise the simple quotient $\mathsf L(\beta)$ is smaller. It is computed degree by degree from the matrices $Y_i$ at numerical values:
## let $T_0=(1)$ and, for the multidegree $d$, let $T_d$ be a basis of the row space of the stacked matrices $T_{d-\varepsilon_i}\cdot Y_i[\text{degree }d-\varepsilon_i,\ \text{degree }d]$.
## Then $\dim\mathsf L(\beta)_d=\mathrm{rank}\,T_d$ (these rows are the functionals $w\mapsto(Y_{u_1}\cdots Y_{u_k}w)_{\text{component on }v}$, i.e. the Shapovalov form in degree $d$).
## `SQG_SimpleQuotient(Yn, degs)` returns the multidegrees and the dimensions, `SQG_HilbertByHeight` adds them up by total degree,
## and `SQG_FirstDrop` gives the first multidegree where $\dim\mathsf L(\beta)_d$ is smaller than $\dim\mathsf V(\beta)_d$ (the degree of the first singular vector).
#############################################################################

# --- [cell 211, code] ---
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

# --- [cell 212, code] ---
# Hilbert series of the simple quotient, by total degree.
SQG_HilbertByHeight := function(S)
    local h, k;
    h := ListWithIdenticalEntries(Maximum(List(S.degrees, Sum)) + 1, 0);
    for k in [1..Length(S.degrees)] do
        h[Sum(S.degrees[k]) + 1] := h[Sum(S.degrees[k]) + 1] + S.dims[k];
    od;
    return h;
end;;

# --- [cell 213, code] ---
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
##  [cell 214, markdown]
##
## The numerical values: $(q_{12},q_{23},q_{13})=(2,3,5)$ and a given $\kappa$; the matrices $Y_i$ are specialized once per weight (`SQG_SpecializeAt`, §15).
#############################################################################

# --- [cell 215, code] ---
# Numerical values: (q12, q23, q13) = (2, 3, 5) and kappa given.  Y_i are specialized once per weight.
indets := [ q12, q23, q13, k1, k2, k3 ];;
qvals  := [ 2, 3, 5 ];;
Ysp    := kv -> List(Y, M -> SQG_SpecializeAt(M, indets, Concatenation(qvals, kv)));;
cAt    := kv -> SQG_SpecializeAt([[cc]], indets, Concatenation(qvals, kv))[1][1];;

#############################################################################
##  [cell 216, markdown]
##
## **A generic weight.** For $\kappa=(2,3,5)$ no factor vanishes, so $\mathsf L(\beta)=\mathsf V(\beta)$ has the Hilbert series of $\mathcal B(V)$.
#############################################################################

# --- [cell 217, code] ---
S  := SQG_SimpleQuotient(Ysp([2,3,5]), degs);;
hL := SQG_HilbertByHeight(S);;
Print("  kappa = [2,3,5]:  c = ", cAt([2,3,5]), ",  Hilbert series of L = ", hL, ",  dim = ", Sum(hL), "\n");
Verify("generic weight: L(beta) = V(beta), dimension 64", hL = [1,3,5,8,10,10,10,8,5,3,1]);

#############################################################################
##  [cell 218, markdown]
##
## **One vanishing factor.** One weight for each positive root, chosen so that exactly the factor of that root vanishes (`SQG_Indicator` and `bits` give the 0/1 pattern of vanishing factors, one entry per root in the order of §3).
## In each case $c(\beta)=0$, the simple quotient has dimension $32$ (half of $64$),
## and the **first multidegree where $\mathsf L(\beta)$ is smaller than $\mathsf V(\beta)$ is exactly the root**: the singular vector sits in the degree of the root whose factor vanishes.
#############################################################################

# --- [cell 219, code] ---
# The pattern of vanishing factors of c: a 0/1 vector with one entry per positive root (numerical kappa, braiding qmNum).
SQG_Indicator := function(condition)
    if condition then
        return 1;
    fi;
    return 0;
end;;
bits := kv -> List(rdeg, b -> SQG_Indicator(IsZero(SQG_RootFactor(qmNum, kv, b))));;

# --- [cell 220, code] ---
# One weight per root (convex order); only the factor of that root vanishes.
kappaOfRoot := [ [1, 2, 3],          # alpha1:              1 - kappa1 = 0
                 [2, -1/2, 3],       # alpha1+alpha2:       1 + kappa1 kappa2 = 0
                 [2, 3, 1/6],        # alpha1+alpha2+alpha3: 1 - kappa1 kappa2 kappa3 = 0
                 [2, 1, 3],          # alpha2:              1 - kappa2 = 0
                 [3, 2, -1/2],       # alpha2+alpha3:       1 + kappa2 kappa3 = 0
                 [2, 3, 1] ];;       # alpha3:              1 - kappa3 = 0

# --- [cell 221, code] ---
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

# --- [cell 222, code] ---
SQG_Table(rec(
    columns := [ "root", "kappa", "c", "Hilbert series of L", "dim" ],
    rows    := rootRows ));

#############################################################################
##  [cell 223, markdown]
##
## **A grid of weights.** All $\kappa\in\{1,-1,2,-\tfrac12\}^3$ (64 weights, $q=(2,3,5)$). For each weight the cell computes $c(\beta)$, the dimension of $\mathsf L(\beta)$ and the *pattern* of vanishing factors
## (a $0/1$ vector, one entry per root). It checks that $\dim\mathsf L(\beta)=64$ **iff** $c(\beta)\ne0$, that $c(\beta)=0$ iff some factor vanishes, and that the dimension depends only on the pattern
## (on this grid); then the table of patterns that occur is printed.
#############################################################################

# --- [cell 224, code] ---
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

# --- [cell 225, code] ---
Print("  weights computed: ", Length(table), "\n");
Verify("on the 64 weights:  dim L = 64  <=>  c <> 0  <=>  no factor vanishes", agree);
Verify("on the grid, dim L depends only on the pattern of vanishing factors",
       Length(Set(List(table, r -> [ r[1], r[2] ]))) = Length(Set(List(table, r -> r[1]))));

# --- [cell 226, code] ---
# One line per pattern: vanishing factors (roots in the order a1, a1+a2, a1+a2+a3, a2, a2+a3, a3), dim L, one example.
firstOf  := pt -> First(table, t -> t[1] = pt);;
patterns := Set(List(table, r -> r[1]));;
SortBy(patterns, pt -> [ Sum(pt), -firstOf(pt)[2], pt ]);

# --- [cell 227, code] ---
SQG_Table(rec(
    columns := [ "pattern", "dim L", "example kappa" ],
    rows    := List(patterns, pt -> [ JoinStringsWithSeparator(List(pt, String), ""), firstOf(pt)[2], firstOf(pt)[3] ]) ));

#############################################################################
##  [cell 228, markdown]
##
## Reading the table (the weights are a sample of the weight space, not a classification):
##
## * The first row is the generic situation, $c(\beta)\neq0$: $\mathsf L(\beta)=\mathsf V(\beta)$ and the dimension is $64$.
## * The six rows with a single $1$ are the six roots: **one vanishing factor gives $\dim\mathsf L(\beta)=32$**, half of the Verma module, and (see above) the singular vector sits in the multidegree of that root.
## * When several factors vanish at the same time the simple module is smaller (the dimensions that occur on this grid are listed in the table), down to the **trivial module** of dimension $1$ (all the $x_i$ act by $0$) at $\kappa=(1,1,1)$.
## * The Hilbert series of $\mathsf L(\beta)$ for each weight can be obtained with `SQG_HilbertByHeight(SQG_SimpleQuotient(Ysp(kv), degs))`.
#############################################################################

#############################################################################
##  [cell 229, markdown]
##
## ### All the sets of vanishing factors that occur
##
## The six factors of $c(\beta)$ vanish when $\kappa_1=1$, $\kappa_1\kappa_2=-1$, $\kappa_1\kappa_2\kappa_3=1$, $\kappa_2=1$, $\kappa_2\kappa_3=-1$, $\kappa_3=1$.
## Not every subset of the six equations can hold at the same time (for example $\kappa_1=1$, $\kappa_2=1$ and $\kappa_1\kappa_2=-1$ contradict each other),
## so only some of the $2^6=64$ patterns of vanishing factors occur. The first cell scans $36^3=46656$ weights with $\kappa_i\in\{\zeta^a2^b\}$ ($\zeta=e^{2\pi i/12}$, $a\in\mathbb Z/12$, $b\in\{-1,0,1\}$)
## and collects the patterns (cheap: only the six factors are evaluated). The second cell takes up to three weights with $\kappa_i\in\{\pm2^b:|b|\le2\}$ for each pattern and computes $\dim\mathsf L(\beta)$ there.
## This is a computation on the weights scanned, not a proof that no other pattern occurs.
#############################################################################

# --- [cell 230, code] ---
# Scan of the weights kappa_i = zeta^a * 2^b (zeta = E(12), b = -1, 0, 1); only the pattern of vanishing factors is computed.
zetaGrid    := Set(Concatenation(List([0..11], a -> List([-1..1], b -> E(12)^a * 2^b))));;
patternsAll := Set(List(Tuples(zetaGrid, n), kv -> bits(kv)));;
Print("  weights scanned: ", Length(zetaGrid)^n, ",  patterns of vanishing factors that occur: ", Length(patternsAll), " (of 64)\n");

# --- [cell 231, code] ---
# Up to three sample weights kappa_i = +-2^b (|b| <= 2) for each pattern, and the dimension of L(beta) at each of them.
sampleGrid := Set(Concatenation(List([-2..2], b -> 2^b), List([-2..2], b -> -2^b)));;
samples    := List(patternsAll, pt -> []);;
for kv in Tuples(sampleGrid, n) do
    ip := Position(patternsAll, bits(kv));
    if ip <> fail and Length(samples[ip]) < 3 then
        Add(samples[ip], kv);
    fi;
od;
dimsByPattern := List(samples, sm -> Set(List(sm, kv -> Sum(SQG_SimpleQuotient(Ysp(kv), degs).dims))));;

# --- [cell 232, code] ---
Verify("every pattern has at least one sample weight", ForAll(samples, sm -> Length(sm) >= 1));
Verify("for each pattern, the sample weights give one single dimension", ForAll(dimsByPattern, dd -> Length(dd) = 1));
Verify("29 patterns occur", Length(patternsAll) = 29);
SQG_Table(rec(
    columns := [ "dim L", "patterns" ],
    rows    := List(Reversed(Set(List(dimsByPattern, x -> x[1]))), dd ->
                    [ dd, JoinStringsWithSeparator(List(Filtered([1..Length(patternsAll)], ip -> dimsByPattern[ip][1] = dd),
                                                        ip -> JoinStringsWithSeparator(List(patternsAll[ip], String), "")), ", ") ]) ));

#############################################################################
##  [cell 233, markdown]
##
## ### An example with a group: $\Gamma=(\mathbb Z/4)^3$
##
## Take $q_{12}=q_{23}=i$ and $q_{13}=1$ (so that $q_{21}=-1/q_{12}=i$ and $q_{31}=1$): this is the braiding of $\Gamma=\langle g_1\rangle\times\langle g_2\rangle\times\langle g_3\rangle\simeq(\mathbb Z/4)^3$
## with $\chi_1=(-1,i,1)$, $\chi_2=(i,-1,i)$, $\chi_3=(1,i,-1)$ on $(g_1,g_2,g_3)$. The weights $\beta=(u,\lambda)$ of the double are $64^2=4096$; as $\lambda$ runs over the characters, $(\kappa_1,\kappa_2,\kappa_3)$ runs once over $\{1,i,-1,-i\}^3$,
## so each of the $64$ triples occurs for $4096/64=64$ weights. The cells compute $\dim\mathsf L(\beta)$ for the $64$ triples (`Ysp` and `cAt` read the global `qvals`, which is set to these values and restored afterwards).
#############################################################################

# --- [cell 234, code] ---
qvals  := [ E(4), E(4), 1 ];;            # Ysp and cAt read qvals
qmZ    := SQG_BraidingFromDiagram(vertexLabels, edgeLabels, [ [0, E(4), 1], [0, 0, E(4)], [0, 0, 0] ]);;
fourth := [ 1, E(4), -1, -E(4) ];;
tableZ := List(Tuples(fourth, n), kv -> [ Sum(SQG_SimpleQuotient(Ysp(kv), degs).dims), IsZero(cAt(kv)),
                                          List(rdeg, b -> SQG_Indicator(IsZero(SQG_RootFactor(qmZ, kv, b)))) ]);;
qvals  := [ 2, 3, 5 ];;                  # restored

# --- [cell 235, code] ---
Verify("(Z/4)^3: dim L = 64 iff c <> 0", ForAll(tableZ, r -> (r[1] = 64) = (not r[2])));
Verify("(Z/4)^3: 15 triples with c <> 0, i.e. 960 weights with V(beta) simple", Number(tableZ, r -> not r[2]) = 15);
Verify("(Z/4)^3: the 29 patterns of vanishing factors occur", Set(List(tableZ, r -> r[3])) = patternsAll);

# --- [cell 236, code] ---
SQG_Table(rec(
    columns := [ "dim L", "triples kappa", "weights = 64 * triples" ],
    rows    := List(Collected(List(tableZ, r -> r[1])), r -> [ r[1], r[2], 64 * r[2] ]) ));

#############################################################################
##  [cell 237, markdown]
##
## ## 19. Cross-check: rank 2 with the same functions
##
## Nothing above is specific to rank 3 except the data of §8 (root multidegrees, heights, the two functions `SQG_RootVectors`/`SQG_RelsOf`), the diagram of §7 and the rule table of §13.
## As a test of the generality of the code, the **rank-2 algebra of dimension 8** is recomputed here with the very same functions (`SQG_BraidingFromDiagram`, `SQG_AdC`, `SQG_EvalPoly`, `SQG_PBWExponents`, `SQG_PBWElement`,
## `NormalCoords`, `LeftMat`, `DerMat`, `YMat`, `SQG_RootFactor`, ...), only with the data of type $A_2$ at $q=-1$: roots $\alpha_1<\alpha_1+\alpha_2<\alpha_2$, relations $x_1^2=x_{12}^2=x_2^2=0$.
## The results must agree with the rank-2 notebook: $\dim=8$, Hilbert series $[1,2,2,2,1]$, and $c(\beta)=-2q_{12}^{-2}(1-\kappa_1)(1-\kappa_2)(1+\kappa_1\kappa_2)$.
#############################################################################

# --- [cell 238, code] ---
# Type A2 at q = -1: braiding, root vectors (convex order x1 < x12 < x2) and the three relations x_beta^2 = 0.
qm2      := SQG_BraidingFromDiagram([ -1, -1 ], [ [0, -1], [0, 0] ], [ [0, q12], [0, 0] ]);;
gens2    := List([1..2], SQG_Gen);;
rdeg2    := [ [1,0], [1,1], [0,1] ];;
heights2 := [ 2, 2, 2 ];;
roots2   := [ gens2[1], SQG_AdC(qm2, gens2[1], [1,0], gens2[2], [0,1]), gens2[2] ];;
rels2    := List(roots2, r -> SQG_MulPoly(r, r));;

# --- [cell 239, code] ---
GB2 := SGrobner(rels2);;
A2  := rec( GB := GB2, B := List(BaseQA(GB2, 2, 0), p -> p[1][1]), dim := DimQA(GB2, 2), one := One(q12) );;

# --- [cell 240, code] ---
exps2 := SQG_PBWExponents(heights2, rdeg2);;
degs2 := List(exps2, e -> SQG_PBWDegree(e, rdeg2));;
pbw2  := List(exps2, e -> SQG_PBWElement(e, roots2));;

# --- [cell 241, code] ---
Verify("rank 2: dim = 8", A2.dim = 8);
Verify("rank 2: Hilbert series [1,2,2,2,1] = prod (1 + t^|beta|)",
       SQG_PBWHilbert(List(rdeg2, Sum), heights2) = [1,2,2,2,1]);
Verify("rank 2: det P is a unit of the Laurent ring", SQG_IsLaurentUnit(DeterminantMat(CoordMat(A2, pbw2))));
Verify("rank 2: the stacked derivations have rank dim - 1 = 7 (the relations define B(V))",
       RankMat(Concatenation(List([1,2], i -> DerMat(A2, i, pbw2, qm2)))) = 7);

# --- [cell 242, code] ---
# Left multiplication, Verma module and the scalar c in rank 2.
L2m    := List([1,2], i -> LeftMat(A2, gens2[i], pbw2));;
Y2m    := List([1,2], i -> YMat(A2, i, pbw2, qm2, [ k1, k2 ]));;
Yroot2 := List(roots2, r -> SQG_EvalPoly(r, Y2m));;
Ytop2  := Product(Reversed(Yroot2));;
c2     := SQG_Cancel(Ytop2[1][8]);;

# --- [cell 243, code] ---
Verify("rank 2: the Y-root vectors square to zero", ForAll(Yroot2, M -> IsZero(M^2)));
Verify("rank 2: c = -2 q12^-2 (1-kappa1)(1-kappa2)(1+kappa1 kappa2)  (as in the rank-2 notebook)",
       IsZero(c2 + 2 * q12^-2 * (1 - k1) * (1 - k2) * (1 + k1*k2)));
Verify("rank 2: c = -2 q12^-2 * product over the three roots of SQG_RootFactor",
       IsZero(c2 + 2 * q12^-2 * Product(List(rdeg2, b -> SQG_RootFactor(qm2, [ k1, k2 ], b)))));

#############################################################################
##  [cell 244, markdown]
##
## **A table of weights in rank 2.** For ten values of $(\kappa_1,\kappa_2)$ and $q_{12}=2$, the table gives the scalar $c(\beta)$, the Hilbert series of the simple quotient $\mathsf L(\beta)$ and its dimension. The simple quotient has dimension $8$ (the Verma module) exactly when $c(\beta)\neq0$.
#############################################################################

# --- [cell 245, code] ---
# Rank 2, q12 = 2: for each weight (kappa1, kappa2), the scalar c,
# the Hilbert series of L(beta) and its dimension.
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

# --- [cell 246, code] ---
Verify("rank 2: the dimensions of L are 8, 8, 8, 4, 4, 4, 4, 3, 3, 1 for the ten weights",
       List(rows2, r -> r[5]) = [ 8, 8, 8, 4, 4, 4, 4, 3, 3, 1 ]);
Verify("rank 2: dim L = 8 exactly when c <> 0, and c = -2 q12^-2 (1-kappa1)(1-kappa2)(1+kappa1 kappa2) in every row",
       ForAll(rows2, r -> (r[5] = 8) = (not IsZero(r[3])) and r[3] = -2 * 2^-2 * (1 - r[1]) * (1 - r[2]) * (1 + r[1] * r[2])));

#############################################################################
##  [cell 247, markdown]
##
## ## 20. Adapting the notebook to another Nichols algebra of diagonal type
##
## To compute the same objects for another finite-dimensional Nichols algebra of diagonal type with $n$ generators:
##
## 1. **Diagram (§7).** Give the vertex labels `vertexLabels`, the edge labels `edgeLabels` and the chosen entries `upperEntries` (indeterminates or numbers), and build `qm` with `SQG_BraidingFromDiagram`.
#############################################################################

#############################################################################
##  [cell 248, markdown]
##
## 2. **Root data (§8).** Give the list `rdeg` of the multidegrees of the positive roots in a convex order, their `heights` (here all $2$), the function `SQG_RootVectors` (the braided commutators that define the root vectors, as polynomials)
##    and `SQG_RelsOf` (the defining relations, from the literature on presentations of Nichols algebras of diagonal type). Rank 3 needed one relation that is *not* a power of a root vector or a Serre relation (§9 shows how to detect that).
## 3. **Quotient (§9).** Build the record `A` inline with `SGrobner`, `BaseQA`, `DimQA`; the dimension must be finite. Check the dimension and the Hilbert series against `SQG_PBWHilbert`.
## 4. **PBW basis (§10).** `SQG_PBWExponents`, `SQG_PBWElement`; check that $\det P$ is a Laurent unit. Optionally check with `DerMat` that the relations define $\mathcal B(V)$ (derivations: the relations are annihilated, the stacked rank is $\dim-1$).
#############################################################################

#############################################################################
##  [cell 249, markdown]
##
## 5. **Matrices (§11–16), Verma module (§17), $c(\beta)$ (§18), simple quotient (§18).** Unchanged. The table of commutation rules (§13) is specific to the type; the six steps and the closed form of $c(\beta)$ have to be re-derived (the pattern of `SQG_RootFactor` is a guide, not a proof).
##
## Cases that need a coefficient field other than $\mathbb Q(q_{12},q_{23},q_{13})$ (roots of unity: `CF(n)`, or finite fields) also run through the same functions as long as the coefficients support `*` and `^-1`.
## The functions that use GBNP are kept without the prefix; the functions with prefix `SQG_` never call GBNP and are the candidates for a small package.
#############################################################################

#############################################################################
##  [cell 250, markdown]
##
## ### Quick reference (summary)
##
## | functions | purpose |
## |---|---|
## | `SQG_MulPoly`, `SQG_AddPoly`, `SQG_Gen`, ... | arithmetic with GBNP polynomials |
## | `SQG_BraidingFromDiagram`, `SQG_Chi` | braiding matrix from the diagram; the bicharacter $\chi$ |
## | `SQG_AdC`, `SQG_EvalPoly` | braided commutator; a polynomial evaluated on matrices |
## | `SQG_RootVectors`, `SQG_RelsOf` | **type-specific:** root vectors, defining relations |
## | `SQG_PBWExponents`, `SQG_PBWElement`, ... | the PBW basis: names, degrees, Hilbert series |
## | `SQG_SkewDer`, `DerMat`, `LeftMat`, ... | skew derivations, normal forms, matrices of multiplication |
## | `SQG_SpecializeAt`, `RunPipeline`, `SQG_Cancel` | numerical values; lowest terms |
## | `SQG_RuleTable`, `SQG_LeftMatByRules` | the matrices rebuilt from the commutation rules |
## | `SQG_YAction`, `YMat`, `SQG_RootFactor`, ... | the Verma module and $c(\beta)$ |
## | `SQG_SimpleQuotient`, `SQG_HilbertByHeight`, ... | the simple quotient $\mathsf L(\beta)$ |
## | `SQG_Table` | the HTML tables |
#############################################################################

#############################################################################
##  [cell 251, markdown]
##
## ### Quick reference
##
## | function | purpose | in the rank-2 notebook |
## |---|---|---|
## | `SQG_MulPoly(p, r)`, `SQG_AddPoly(p, r, c)`, `SQG_Gen(i)`, `SQG_Product(list)`, `SQG_PolyEqual(p, r)` | product, combination, generators, products and equality of GBNP polynomials | `SQG_MulPoly`, `SQG_PolyEqual` (the others are new) |
## | `SQG_BraidingFromDiagram(d, edge, upper)`, `SQG_Chi(qm, a, b)` | braiding matrix from the diagram; the bicharacter $\chi$ | new (hard-coded for two generators) |
## | `SQG_AdC(qm, x, a, y, b)`, `SQG_EvalPoly(p, M)` | braided commutator of polynomials; a polynomial evaluated on matrices | new |
## | `SQG_RootVectors(qm)`, `SQG_RelsOf(qm)` | **type-specific:** root vectors and defining relations (polynomials) | `SQG_RelsOf(q)`, `SQG_PBWBasis(q)` |
## | `SQG_PBWExponents`, `SQG_PBWDegree`, `SQG_PBWElement`, `SQG_PBWElementUp`, `SQG_PBWName`, `SQG_PBWHilbert` | PBW basis (decreasing / increasing order), its degrees, names and Hilbert series | `SQG_PBWBasis(q)` only |
## | `SQG_SkewDer(i, p, qm)`, `SQG_XIJ(i, j, qm)`, `SQG_MultiDegree`, `SQG_RelationDegree` | skew derivations, $x_{ij}$ and degrees | `SQG_SkewDer` |
## | `SQG_IsLaurentUnit(f)`, `SQG_IsLaurent(f)`, `SQG_IsLaurentTerm(f)` | units / Laurent polynomials / integer times a Laurent monomial | new |
## | `SQG_Cancel(f)`, `SQG_CancelMat(M)` | rational functions in lowest terms (gcd cancellation) | new |
## | `SQG_ShowNonzero(M)`, `SQG_NumNonzero(M)`, `SQG_GradedOK(M, d, degs)` | printing and grading of matrices | `SQG_ShowNonzero`, `SQG_gradedOK` (rank 2: fixed degrees) |
## | `SQG_ApplyPBW(e, Lroot)` | PBW element applied to $1$ | new |
## | `SQG_RuleTable`, `SQG_Straighten`, `SQG_Collect`, `SQG_LeftMatByRules`, `SQG_RuleCorrection` | the commutation rules as data: matrices of $x_k\cdot$ rebuilt from the rules alone | new (rank 2: closed formulas typed by hand) |
## | `NormalCoords(A, p)`, `CoordMat(A, basis)` (GBNP) | coordinates in the normal monomials; change-of-basis matrix | same |
## | `LeftMat(A, x, basis)` (GBNP) | matrix of $y\mapsto xy$ (column convention) | same (`RightMat` is not needed here) |
## | `DerMat(A, i, basis, qm)` (GBNP) | matrix of the skew derivation $\partial_i$ | new |
## | `CountNormalWords(rl, target)` (GBNP) | normal words of a multidegree for the quotient by `rl` | new |
## | `SQG_SpecializeAt(M, indets, vals)` | substitute numerical values (with gcd cancellation) | `SQG_SpecializeAt(M, vals)` |
## | `RunPipeline(qv, exps)` (GBNP) | recompute everything from scratch at numerical values | `RunPipeline(val)` |
## | `SQG_YAction(i, p, qm, kappa)`, `YMat(A, i, basis, qm, kappa)` (GBNP), `SQG_KMatrices(qm, kappa, degs)` | action and matrix of $y_i$ on the Verma module; the matrices $K_i$ | rank 2: `SQG_YAction(i, p)`, `YMat(A, i, basis)` with global `qmat`, `kappa` |
## | `SQG_TopRow(e, Lroot)` | last row of $L_{e}$: the coefficients of the top element in $e\cdot e_j$ (pairing of §18) | new |
## | `SQG_RootFactor(qm, kappa, b)` | the factor of $c(\beta)$ of the root of multidegree $b$ | new |
## | `SQG_SimpleQuotient(Yn, degs)`, `SQG_HilbertByHeight(S)`, `SQG_FirstDrop(S, degs)` | simple quotient $\mathsf L(\beta)$: dimensions by multidegree, Hilbert series, first singular degree | `SQG_SimpleHilbert(vals)` (rank 2 only) |
## | `SQG_Table(t)` | table drawn from a record (HTML in Jupyter, aligned text in plain GAP) | new |
#############################################################################
