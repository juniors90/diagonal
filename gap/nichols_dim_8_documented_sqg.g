#############################################################################
##
##  GENERATED FILE - DO NOT EDIT BY HAND.
##  Source notebook: notebook/nichols_dim_8_documented_sqg.ipynb
##  The file is regenerated with `make gap` (scripts/nb2g.py).
##
#############################################################################

#############################################################################
##  [cell 1, markdown]
##
## # A rank-2 Nichols algebra of dimension 8 — generic parameter $q_{12}$ (GAP + GBNP)
##
## This notebook computes the **regular representation** of the Nichols algebra $\mathcal B(V)$ defined in §1
## **with $q_{12}$ an indeterminate**: every number below is an element of the field of rational functions
## $\mathbb Q(q_{12})$, and $q_{21}$ is *not* a second parameter, it is forced to be $q_{21}=-q_{12}^{-1}$.
## A value of $q_{12}$ is plugged in only at the very end, when (and if) you need it.
##
## It uses the GAP package **GBNP** (non-commutative Gröbner bases) and does the following:
##
## 1. §5–6 sets up the parameter, a small patch that lets GBNP work over $\mathbb Q(q_{12})$, and non-commutative polynomials;
## 2. §7 explains, with skew derivations, **why** $q_{12}q_{21}=-1$ is needed (it is what makes $x_{12}^2=0$);
## 3. §8–9 computes a Gröbner basis of $\mathcal B(V)$, its dimension, its Hilbert series and the normal monomials;
## 4. §10 checks that $x_2^a\,x_{12}^b\,x_1^c$ ($a,b,c\in\{0,1\}$) is a PBW basis for **every** $q_{12}\neq 0$ (the change-of-basis matrix is invertible over $\mathbb Z[q_{12}^{\pm1}]$);
## 5. §11–14 gives the **matrices of left multiplication by $x_1$, $x_2$ and $x_{12}$** in the PBW basis, as matrices over $\mathbb Q(q_{12})$, and checks them (relations, grading, closed formulas, regular representation);
## 6. §15 turns them into numerical matrices for any value of $q_{12}$, cross-checked against a from-scratch computation at that value;
## 7. §16 shows how to get the matrices in any other basis (change of basis);
## 8. §17–18 go to the **Verma module** $\mathsf V(\beta)=\mathcal B(V)\otimes\Bbbk_\beta$: the matrices of $y_1$, $y_2$ and of the $K_i$ with *symbolic* $\kappa_1,\kappa_2$, the product $y_{\mathrm{top}}x_{\mathrm{top}}$ and the weights for which it vanishes.
##
## The by-hand derivations of everything computed here are in the written notes (§11.4 and §11.5 there); this notebook is the last step, it **verifies** them.
##
## ## 1. The braided vector space
##
## Let $V$ be a braided vector space of **diagonal type** with basis $x_1,x_2$ and braiding
## $$c(x_i\otimes x_j)=q_{ij}\,x_j\otimes x_i ,\qquad
## (q_{ij})=\begin{pmatrix}-1 & q_{12}\\ q_{21} & -1\end{pmatrix},\qquad q_{12}q_{21}=-1\ \ \Longleftrightarrow\ \ q_{21}=-q_{12}^{-1}.$$
##
## **Generalized Dynkin diagram** (Heckenberger): two vertices, both labelled $q_{11}=q_{22}=-1$, joined by an edge labelled $\tilde q_{12}=q_{12}q_{21}=-1$:
## ```
##   -1          -1       (vertex labels q11 = q22 = -1)
##    o----------o
##         -1             (edge label q12*q21 = -1)
## ```
##
## ## 2. Name of this Nichols algebra
##
## * **Cartan type $A_2$ at $q=-1$.** A diagonal braiding is of Cartan type if $q_{ii}=q$ and $q_{ij}q_{ji}=q_{ii}^{a_{ij}}$ for a Cartan matrix $(a_{ij})$. Here $q=-1$ (a root of unity of order $N=2$) and $a_{12}=a_{21}=-1$, so $q_{12}q_{21}=(-1)^{-1}=-1$.
##   Hence $\mathcal B(V)\simeq u_{q}^{+}(\mathfrak{sl}_3)$ for $q=-1$: the positive part of the (Lusztig) **small quantum group of $\mathfrak{sl}_3$** at a 2nd root of unity, and
##   $$\dim\mathcal B(V)=N^{|\Phi^+|}=2^3=8 .$$
## * At $q=-1$ the standard type $A_2$ and the **super type $A(1|0)$** ($=\mathfrak{sl}(2|1)$, two odd roots) diagrams coincide, so it is also the $q=-1$ member of that family. (If the edge label is not $-1$, the Nichols algebra is infinite-dimensional because $x_{12}$ is not nilpotent; see §7.) It appears in Heckenberger's classification of rank-2 finite-dimensional Nichols algebras of diagonal type.
## * The dimension and Hilbert series do **not** depend on $q_{12}$: all braidings with the same $q_{11},q_{22},q_{12}q_{21}$ are twist-equivalent. The *matrices* do depend on $q_{12}$, and that dependence is what this notebook computes.
##
## ## 3. Structure
##
## * Positive roots $\Phi^+=\{\alpha_1,\ \alpha_2,\ \alpha_1+\alpha_2\}$, with root vectors
##   $$x_1,\qquad x_2,\qquad x_{12}:=\mathrm{ad}_c(x_1)(x_2)=x_1x_2-q_{12}\,x_2x_1 .$$
## * $q_{\beta\beta}=-1$ for each of the three roots (for $\alpha_1+\alpha_2$: $q_{11}q_{22}q_{12}q_{21}=q_{12}q_{21}=-1$), so each root vector has height 2:
##   $$x_1^2=0,\qquad x_2^2=0,\qquad x_{12}^2=0 .$$
##   These are defining relations of $\mathcal B(V)$. The Serre relation $(\mathrm{ad}_c x_1)^2(x_2)=0$ is a consequence because $q_{11}=-1$.
## * **PBW basis** (order of the board):
##   $$1,\ x_1,\ x_2,\ x_{12},\ x_2x_1,\ x_{12}x_1,\ x_2x_{12},\ x_2x_{12}x_1 \quad(=x_2^a x_{12}^b x_1^c).$$
## * Hilbert series $(1+t)^2(1+t^2)=1+2t+2t^2+2t^3+t^4$; the top degree is $4$ (spanned by $x_2x_{12}x_1$, equivalently by $x_1x_2x_1x_2$).
## * Gröbner basis (deg-lex, $x_1<x_2$): $\ x_1^2,\ \ x_2^2,\ \ x_2x_1x_2x_1+q_{12}^{-2}\,x_1x_2x_1x_2$.
## * $\mathbb Z^2$-grading: $\deg x_1=(1,0)$, $\deg x_2=(0,1)$.
## * Hand-derived commutation rules (checked by the notebook): $x_1x_{12}=-q_{12}\,x_{12}x_1$, $\ x_{12}x_2=-q_{12}\,x_2x_{12}$, $\ x_1x_2=x_{12}+q_{12}\,x_2x_1$, $\ x_1\,(x_2x_{12})=-q_{12}^2\,x_2x_{12}x_1$.
##
## ## 4. Conventions for the matrices
##
## Basis order $e_1,\dots,e_8$ = $(1,\ x_1,\ x_2,\ x_{12},\ x_2x_1,\ x_{12}x_1,\ x_2x_{12},\ x_2x_{12}x_1)$.
## The matrix $L_x$ of left multiplication by $x$ acts on **column** coordinate vectors: column $j$ of $L_x$ is the coordinate vector of $x\cdot e_j$.
## (Take the transpose if you prefer row vectors.)
##
## In code, the mathematical $q_{12}$ is the variable `q12` and $q_{21}$ is `q21`.
#############################################################################

#############################################################################
##  [cell 2, markdown]
##
## ## 5. Setup: GBNP, the parameter $q_{12}$ and a small patch
##
## **Loading.** `LoadPackage("GBNP")` loads the non-commutative Gröbner basis package.
##
## **Why a patch is needed.** GBNP normalizes polynomials by dividing the *list of coefficients* by its first entry
## (`pol[2] / pol[2][1]` inside `MkMonicNP`). GAP defines "list divided by scalar" only for numbers, so with coefficients in
## $\mathbb Q(q_{12})$ GBNP stops with *"no method found for `/`"*. Multiplying by the inverse (`pol[2] * pol[2][1]^-1`) is the
## same operation and works over any field, so we re-define that single function. For rational coefficients the result is identical to the original.
## Nothing else in GBNP needs to change (we checked the full pipeline below).
#############################################################################

# --- [cell 3, code] ---
# Wider output, because entries such as -q12^-2 are wider than plain numbers.
SizeScreen([ 4096, 4096 ]);

# --- [cell 4, code] ---
# Load the non-commutative Groebner basis package.
if LoadPackage("GBNP") <> true then
    Error("The GAP package GBNP is not installed.");
fi;

# --- [cell 5, code] ---
# Patch: normalize a polynomial with  list * c^-1  instead of  list / c  (see the text above).
if IsBoundGlobal("MkMonicNP") then
    MakeReadWriteGlobal("MkMonicNP");
    UnbindGlobal("MkMonicNP");
fi;

# --- [cell 6, code] ---
BindGlobal("MkMonicNP", function(pol)
    if pol = [ [], [] ] then 
         return pol;
    fi;        # zero polynomial
    if IsOne(pol[2][1]) then
        return pol; 
     fi;        # already monic
    return [ pol[1], pol[2] * pol[2][1]^-1 ];       # divide by the first coefficient
end);;

# --- [cell 7, code] ---
pol_test := [
    [ [2], [1], [0] ],
    [ 2, 4, 6 ]
];

# --- [cell 8, code] ---
PrintNP(pol_test);

# --- [cell 9, code] ---
PrintNP(MkMonicNP(pol_test));

# --- [cell 10, code] ---
# Pretty-printing: generator 1 is shown as x1, generator 2 as x2.
GBNP.ConfigPrint(
    "x1", 
    "x2"
);;

# --- [cell 11, code] ---
# A tiny helper that prints a check and stops if it fails.
Verify := function(description, condition)
    Print("  ", description, ": ", condition, "\n");
    if condition <> true then
        Error("check failed: ", description);
    fi;
end;;

#############################################################################
##  [cell 12, markdown]
##
## ### The parameter
##
## `q12` is an **indeterminate over $\mathbb Q$**; all computations take place in $\mathbb Q(q_{12})$.
## The second entry of the braiding is determined by $q_{12}q_{21}=-1$.
#############################################################################

# --- [cell 13, code] ---
# q12 is an indeterminate over the rationals.   q21 is determined by q12*q21 = -1.
q12 := Indeterminate(Rationals, "q12");;
q21 := -1 / q12;;

# --- [cell 14, code] ---

# The braiding matrix (q_ij).
qmat := [ [ -1,  q12 ],
          [ q21, -1  ] ];;

# --- [cell 15, code] ---
Display(qmat);

# --- [cell 16, code] ---
Print("q12 = ", q12, ",   q21 = ", q21, "\n");
Verify("q12 * q21 = -1", IsZero(q12 * q21 + 1));

#############################################################################
##  [cell 17, markdown]
##
## ## 6. Non-commutative polynomials in GBNP
##
## A polynomial is a pair `[ monomials, coefficients ]`; a monomial is a list of generator indices
## (`[1,2]` is $x_1x_2$, and `[]` is the identity $1$). GBNP has no built-in product of two such
## polynomials that we rely on here, so we write a small one.
## The coefficients are elements of $\mathbb Q(q_{12})$, e.g. $x_{12}=x_1x_2-q_{12}\,x_2x_1$ is the pair
## `[ [ [2,1], [1,2] ], [ -q12, 1 ] ]`.
#############################################################################

# --- [cell 18, code] ---
# Product of two non-commutative polynomials p * r in GBNP format.
SQG_MulPoly := function(p, r)
    local mons,
          cfs,
          i,
          j;

    mons := [];
    cfs  := [];
    for i in [1..Length(p[1])] do
        for j in [1..Length(r[1])] do
            Add(mons, Concatenation(p[1][i], r[1][j]));   # concatenate words
            Add(cfs,  p[2][i] * r[2][j]);                  # multiply coefficients
        od;
    od;
    return [ mons, cfs ];
end;;

# --- [cell 19, code] ---
p := [[ [1,2], [1,1] ],[ 2, 3 ]];;
r := [[ [2], [1] ],[ 4, 5 ]];;

# --- [cell 20, code] ---
PrintNP(p);
PrintNP(r);
PrintNP(SQG_MulPoly(p, r));

#############################################################################
##  [cell 21, markdown]
##
## ¿Qué tipo de producto implementa?
##
## Esta función implementa el producto libre de palabras con coeficientes en un anillo (o cuerpo).
##
## Es decir, trabaja con la multiplicación:
##
## $$
## (x_{i_1}\cdots x_{i_m})
## (x_{j_1}\cdots x_{j_n})
## =con
## x_{i_1}\cdots x_{i_m}x_{j_1}\cdots x_{j_n}.
## $$
## No incorpora relaciones adicionales entre los generadores.
##
## Por ejemplo, si estamos trabajando con la relación
## $$
## xy=yx,
## $$
## `SQG_MulPoly` por sí sola no la aplica. Para eso se necesita un procedimiento de reducción mediante las relaciones del álgebra.
##
## En resumen: `SQG_MulPoly` realiza el producto distributivo de dos polinomios no conmutativos, concatenando las palabras y multiplicando sus coeficientes. El resultado se devuelve sin simplificar; de eso se encarga después `StrongNormalFormNP`.
#############################################################################

# --- [cell 22, code] ---
# Equality of two cleaned GBNP polynomials (same monomials, coefficients equal as elements of the field).
# GAP does not compare a constant of Q(q12) with an integer literal as "equal", so we compare differences with IsZero.
SQG_PolyEqual := function(p, r)
    return p[1] = r[1] and ForAll([1..Length(p[2])], i -> IsZero(p[2][i] - r[2][i]));
end;;

# --- [cell 23, code] ---
one := [ [ [] ],  [ 1 ] ];;    # the identity 1
x1  := [ [ [1] ], [ 1 ] ];;    # generator x1
x2  := [ [ [2] ], [ 1 ] ];;    # generator x2

# --- [cell 24, code] ---
# x12 = ad_c(x1)(x2) = x1 x2 - q12 x2 x1   (braided commutator)
x12 := [ [ [2,1], [1,2] ], [ -q12, 1 ] ];;

# --- [cell 25, code] ---
Print("x12 = ");  PrintNP(x12);  Print("\n");

#############################################################################
##  [cell 26, markdown]
##
## ## 7. Why $q_{12}q_{21}=-1$ (optional check with skew derivations)
##
## The Nichols algebra is $T(V)/\mathcal J$, where $\mathcal J$ is the largest ideal such that $\partial_i(\mathcal J)\subseteq\mathcal J$ for the
## **skew derivations** $\partial_1,\partial_2$ (with $\partial_i(x_j)=\delta_{i,j}$):
## $$\partial_i(xy)=x\,\partial_i(y)+\partial_i(x)\,(g_i\cdot y),\qquad g_i\cdot x_j=q_{ij}\,x_j .$$
## On a monomial $a_1\cdots a_n$ this gives
## $\partial_i(a_1\cdots a_n)=\sum_{k:\ a_k=i} a_1\cdots a_{k-1}\ \big(\prod_{m>k}q_{i,a_m}\big)\ a_{k+1}\cdots a_n$ with the factors
## $q_{i,a_m}$ collected into a scalar and the letter $a_k$ removed.
##
## The cell below treats $q_{12}=a$ and $q_{21}=b$ as **two independent indeterminates** and computes, with $x_{12}=x_1x_2-a\,x_2x_1$:
##
## * $\partial_1(x_{12})=0$ and $\partial_2(x_{12})=(1-ab)\,x_1$ — so if $ab\ne1$, $x_{12}$ is a genuine nonzero element of the Nichols algebra;
## * $\partial_2(x_{12}^2)\equiv(1-a^2b^2)\,x_1x_2x_1 \pmod{x_1^2,\,x_2^2}$ and $\partial_1(x_{12}^2)=0$.
##
## Since $x_1x_2x_1\neq0$ in $\mathcal B(V)$, the element $x_{12}^2$ lies in the Nichols ideal iff $1-a^2b^2=0$, i.e. $ab=\pm1$.
## The case $ab=1$ makes $\partial_2(x_{12})=0$, so $x_{12}=0$ already in degree 2 (a different, smaller algebra); so for a nonzero $x_{12}$ with $x_{12}^2=0$ we need
## $$ab=q_{12}q_{21}=-1 .$$
## This is the relation between $q_{12}$ and $q_{21}$ used everywhere in this notebook.
#############################################################################

# --- [cell 27, code] ---
# Two independent parameters, a = q12 and b = q21 (no relation imposed here).
a := Indeterminate(Rationals, "a");;
b := Indeterminate(Rationals, "b");;

# --- [cell 28, code] ---
qgen := [ [ -1, a ], [ b, -1 ] ];;

# --- [cell 29, code] ---
Display(qgen);;

# --- [cell 30, code] ---
# Skew derivation d_i of a polynomial p, for the braiding matrix qm  (formula in the text above).
SQG_SkewDer := function(i, p, qm)
    local mons, 
          cfs, 
          m, 
          k, 
          w, 
          s;

    mons := [];  cfs := [];
    for m in [1..Length(p[1])] do
        w := p[1][m];
        for k in [1..Length(w)] do
            if w[k] = i then
                # g_i acts on the letters to the right of position k by the scalar prod q_{i,a_m}
                s := Product(w{[k+1..Length(w)]}, j -> qm[i][j]);
                Add(mons, Concatenation(w{[1..k-1]}, w{[k+1..Length(w)]}));   # delete the letter a_k
                Add(cfs,  p[2][m] * s);
            fi;
        od;
    od;
    if mons = [] then 
        return [ [], [] ]; 
    fi;
    return [ mons, cfs ];
end;;

# --- [cell 31, code] ---
x12gen := [ [ [2,1], [1,2] ], [ -a, 1 ] ];;      # x1 x2 - a x2 x1

# --- [cell 32, code] ---
PrintNP(x12gen);

# --- [cell 33, code] ---
d1 := StrongNormalFormNP(SQG_SkewDer(1, x12gen, qgen), []);;
d2 := StrongNormalFormNP(SQG_SkewDer(2, x12gen, qgen), []);;

# --- [cell 34, code] ---
Verify("d1(x12) = 0", d1 = [ [], [] ]);
Verify("d2(x12) = (1 - a b) x1", SQG_PolyEqual(d2, [ [ [1] ], [ 1 - a*b ] ]));

# --- [cell 35, code] ---
# x12^2, and its derivatives; reduce d2 modulo the relations x1^2 = x2^2 = 0 (they hold in degree <= 3).
sq  := SQG_MulPoly(x12gen, x12gen);;
GB0 := SGrobner([ SQG_MulPoly(x1,x1), SQG_MulPoly(x2,x2) ]);;
Verify("d1(x12^2) = 0", StrongNormalFormNP(SQG_SkewDer(1, sq, qgen), []) = [ [], [] ]);

# --- [cell 36, code] ---
d2sq := StrongNormalFormNP(SQG_SkewDer(2, sq, qgen), GB0);;
Print("  d2(x12^2) mod (x1^2, x2^2) has monomials ", d2sq[1], " and coefficients ", d2sq[2], "\n");
Verify("d2(x12^2) = (1 - a^2 b^2) x1x2x1  mod (x1^2, x2^2)", SQG_PolyEqual(d2sq, [ [ [1,2,1] ], [ 1 - a^2*b^2 ] ]));

# --- [cell 37, code] ---
# With the relation q21 = -1/q12 the coefficient vanishes:
Verify("1 - a^2 b^2 = 0 when b = -1/a", IsZero(Value(1 - a^2*b^2, [a, b], [q12, q21])));

#############################################################################
##  [cell 38, markdown]
##
## ## 8. Defining relations and Gröbner basis
##
## $x_1^2=0,\quad x_2^2=0,\quad x_{12}^2=0$. `SGrobner` computes a (reduced) Gröbner basis for the
## length-lexicographic order with $x_1<x_2$. The data of the algebra $\mathbb Q(q_{12})\langle x_1,x_2\rangle/I$
## (the Gröbner basis `GB`, the normal monomials `B`, the dimension `dim` and the `one` of the coefficient field) is
## bundled **by hand** into a record `A`, so that the later functions (`NormalCoords`, `LeftMat`, ...) work for *any*
## quotient algebra, not only this one. There is no wrapper function: the three GBNP calls (`SGrobner`, `BaseQA`,
## `DimQA`) appear explicitly in one cell, and everything after it only reads the record `A`.
##
## The functions take the parameter as an argument (`SQG_RelsOf(q)`), so the same code runs for the indeterminate `q12` now and
## for a number later (§15).
#############################################################################

# --- [cell 39, code] ---
# Defining relations x1^2, x2^2, x12^2  for the parameter value q (an indeterminate or a number).
SQG_RelsOf := function(q)
    local y12;
    y12 := [ [ [2,1], [1,2] ], [ -q, 1 ] ];        # x12 = x1 x2 - q x2 x1
    return [ SQG_MulPoly(x1, x1), SQG_MulPoly(x2, x2), SQG_MulPoly(y12, y12) ];
end;;

# --- [cell 40, code] ---
rels := SQG_RelsOf(q12);;
Print("Relations:\n");
PrintNPList(rels);

# --- [cell 41, code] ---
# Build the quotient data inline (no wrapper function needed).
#   nGens : number of generators x_1..x_nGens.
#   GB    : reduced Groebner basis of the relations.
#   B     : normal monomials (BaseQA with degree bound 0 means "all normal monomials"; requires a finite-dimensional quotient).
#   one   : the "one" of the coefficient field (used to put every coordinate in that field).
nGens := 2;;
GB := SGrobner(rels);;
B  := List(BaseQA(GB, nGens, 0), p -> p[1][1]);;
A  := rec( GB := GB, B := B, dim := DimQA(GB, nGens), one := One(q12) );;

# --- [cell 42, code] ---
Print("\nGroebner basis (expected: x1^2, x2^2, x2x1x2x1 + q12^-2 x1x2x1x2):\n");
PrintNPList(A.GB);

# --- [cell 43, code] ---
# Programmatic check of the expected Groebner basis (the last element has leading monomial x2x1x2x1).
expectedGB := [ SQG_MulPoly(x1,x1), SQG_MulPoly(x2,x2), [ [ [2,1,2,1], [1,2,1,2] ], [ 1, q12^-2 ] ] ];;

# --- [cell 44, code] ---
Verify("Groebner basis = { x1^2, x2^2, x2x1x2x1 + q12^-2 x1x2x1x2 }", 
        Length(A.GB) = 3 and ForAll(expectedGB, e -> ForAny(A.GB, g -> SQG_PolyEqual(g, e))));

#############################################################################
##  [cell 45, markdown]
##
## ## 9. Dimension, normal monomials and Hilbert series
##
## `DimQA(GB, 2)` returns the dimension of the quotient algebra with 2 generators (stored in `A.dim`).
## `BaseQA` returns the normal monomials as polynomials `[ [mon], [1] ]`, so we keep only the monomial (stored in `A.B`).
#############################################################################

# --- [cell 46, code] ---
Print("Dimension of the Nichols algebra = ", A.dim, "\n");
Print("\nNormal monomials:\n", A.B, "\n");

# --- [cell 47, code] ---
# Hilbert series: number of normal monomials of each degree.
hilb := List([0..Maximum(List(A.B, Length))], d -> Number(A.B, m -> Length(m) = d));;
Print("\nDimension by degree (0,1,2,...): ", hilb, "\n");

# --- [cell 48, code] ---
Verify("dim = 8", A.dim = 8);
Verify("Hilbert series = [1,2,2,2,1]", hilb = [ 1, 2, 2, 2, 1 ]);

#############################################################################
##  [cell 49, markdown]
##
## ## 10. The PBW basis of the board and the change of coordinates
##
## $$e_1,\dots,e_8=1,\ x_1,\ x_2,\ x_{12},\ x_2x_1,\ x_{12}x_1,\ x_2x_{12},\ x_2x_{12}x_1 .$$
##
## `NormalCoords(A, p)` reduces `p` to its normal form modulo the Gröbner basis and returns its coordinate
## vector in the basis `A.B` of normal monomials. `CoordMat(A, basis)` stacks these vectors as rows: this is the
## **change-of-basis matrix** $P$ from the normal monomials to `basis` (row $i$ = coordinates of `basis[i]` in `A.B`).
## A list of 8 polynomials is a basis iff $\det P\neq0$.
##
## Over $\mathbb Q(q_{12})$ we can say more: the PBW elements are a basis for **every** $q_{12}\ne0$ exactly when $\det P$ is a unit of the Laurent ring
## $\mathbb Z[q_{12}^{\pm1}]$, i.e. $\pm q_{12}^k$.
#############################################################################

# --- [cell 50, code] ---
# PBW basis in the order of the board, for the parameter value q.
SQG_PBWBasis := function(q)
    local y12;
    y12 := [ [ [2,1], [1,2] ], [ -q, 1 ] ];
    return [ one,                                       # e1 = 1
             x1,                                        # e2 = x1
             x2,                                        # e3 = x2
             y12,                                       # e4 = x12
             SQG_MulPoly(x2, x1),                       # e5 = x2 x1
             SQG_MulPoly(y12, x1),                      # e6 = x12 x1
             SQG_MulPoly(x2, y12),                      # e7 = x2 x12
             SQG_MulPoly(SQG_MulPoly(x2, y12), x1) ];   # e8 = x2 x12 x1
end;;

# --- [cell 51, code] ---
pbw      := SQG_PBWBasis(q12);;
pbwNames := [ "1", "x1", "x2", "x12", "x2x1", "x12x1", "x2x12", "x2x12x1" ];;

# --- [cell 52, code] ---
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

# --- [cell 53, code] ---
# Change-of-basis matrix: row i = coordinates of basis[i] in the normal monomials.
CoordMat := function(A, basis)
    return List(basis, e -> NormalCoords(A, e));
end;;

# --- [cell 54, code] ---
P := CoordMat(A, pbw);;
Print("P (rows = PBW elements, columns = normal monomials 1,x1,x2,x1x2,x2x1,x1x2x1,x2x1x2,x1x2x1x2):\n");
Display(P);

# --- [cell 55, code] ---
detP := DeterminantMat(P);;
Print("\ndet P = ", detP, "\n");
Verify("det P is a unit of Z[q12, q12^-1]  (= -q12^-2)", IsZero(detP + q12^-2));
Print("  => the 8 PBW elements are a basis of B(V) for every q12 <> 0.\n");

#############################################################################
##  [cell 56, markdown]
##
## ## 11. Matrices of left (and right) multiplication in an arbitrary basis
##
## `LeftMat(A, x, basis)` returns the matrix of $y\mapsto x\,y$ in the basis `basis` (a list of 8 polynomials in GBNP format),
## with the column convention of §4. It works as follows: if $P$ is the change-of-basis matrix of `basis`, the coordinates of
## $x\,e_j$ in the normal monomials are `NormalCoords(A, x*e_j)`, and multiplying by $P^{-1}$ converts them to coordinates in `basis`.
## `RightMat` is the same for $y\mapsto y\,x$.
##
## `SQG_ShowNonzero(M)` prints only the nonzero entries `(row,column) = value`: for these sparse matrices that is the most readable output.
#############################################################################

# --- [cell 57, code] ---
# Matrix of  y -> x*y  in the given basis (column j = coordinates of x * basis[j]).
LeftMat := function(A, x, basis)
    local P, Pinv;
    P := CoordMat(A, basis);
    if IsZero(DeterminantMat(P)) then Error("the given list is not a basis of the algebra"); fi;
    Pinv := P^-1;
    return TransposedMat( List(basis, e -> NormalCoords(A, SQG_MulPoly(x, e)) * Pinv) );
end;;

# --- [cell 58, code] ---
# Matrix of  y -> y*x  in the given basis.
RightMat := function(A, x, basis)
    local P, Pinv;
    P := CoordMat(A, basis);
    if IsZero(DeterminantMat(P)) then Error("the given list is not a basis of the algebra"); fi;
    Pinv := P^-1;
    return TransposedMat( List(basis, e -> NormalCoords(A, SQG_MulPoly(e, x)) * Pinv) );
end;;

# --- [cell 59, code] ---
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
##  [cell 60, markdown]
##
## ## 12. Matrices of $x_1$, $x_2$ and $x_{12}$ in the PBW basis (generic $q_{12}$)
##
## Rows/columns are indexed by $(1,\ x_1,\ x_2,\ x_{12},\ x_2x_1,\ x_{12}x_1,\ x_2x_{12},\ x_2x_{12}x_1)$.
## The entries are elements of $\mathbb Q(q_{12})$ (here they turn out to be polynomials in $q_{12}$).
#############################################################################

# --- [cell 61, code] ---
L1 := LeftMat(A, x1, pbw);;
L2 := LeftMat(A, x2, pbw);;

# Matrix of x12 = x1 x2 - q12 x2 x1  as an operator:  L_x12 = L_x1 L_x2 - q12 L_x2 L_x1
L12 := L1*L2 - q12*L2*L1;;

Print("Basis order: ", pbwNames, "\n");
Print("\nL_x1 (left multiplication by x1):\n");   Display(L1);
Print("\nL_x2 (left multiplication by x2):\n");   Display(L2);
Print("\nL_x12 (left multiplication by x12):\n"); Display(L12);

# --- [cell 62, code] ---
Print("Nonzero entries of L_x1:\n");   SQG_ShowNonzero(L1);
Print("Nonzero entries of L_x2:\n");   SQG_ShowNonzero(L2);
Print("Nonzero entries of L_x12:\n");  SQG_ShowNonzero(L12);

#############################################################################
##  [cell 63, markdown]
##
## ## 13. Sanity checks (all identities hold in $\mathbb Q(q_{12})$, i.e. for every $q_{12}\ne0$)
##
## * the relations hold for the matrices: $L_{x_1}^2=L_{x_2}^2=L_{x_{12}}^2=0$;
## * $L_{x_{12}}$ coincides with the matrix of left multiplication by the polynomial $x_{12}$;
## * the commutation rules $x_1x_{12}=-q_{12}\,x_{12}x_1$ and $x_{12}x_2=-q_{12}\,x_2x_{12}$ hold for the matrices;
## * the matrices respect the $\mathbb Z^2$-grading: $L_{x_1}$ raises degree by $(1,0)$, $L_{x_2}$ by $(0,1)$;
## * the top element $x_2x_{12}x_1$ acts as the matrix unit $E_{8,1}$ (it sends $1$ to the top element and kills everything else).
#############################################################################

# --- [cell 64, code] ---
Verify("L1^2 = 0",   IsZero(L1^2));
Verify("L2^2 = 0",   IsZero(L2^2));
Verify("L12^2 = 0",  IsZero(L12^2));
Verify("L12 = LeftMat(x12)", IsZero(L12 - LeftMat(A, x12, pbw)));

# --- [cell 65, code] ---
# Commutation rules between the root vectors.
Verify("L1*L12 + q12*L12*L1 = 0   (x1 x12 = -q12 x12 x1)", IsZero(L1*L12 + q12*L12*L1));
Verify("L12*L2 + q12*L2*L12 = 0   (x12 x2 = -q12 x2 x12)", IsZero(L12*L2 + q12*L2*L12));

# --- [cell 66, code] ---
# Z^2-degrees of the PBW basis elements (in the board order).
deg := [ [0,0], [1,0], [0,1], [1,1], [1,1], [2,1], [1,2], [2,2] ];;
SQG_gradedOK := function(L, d)
    local i, j;
    for i in [1..8] do for j in [1..8] do
        if not IsZero(L[i][j]) and deg[i] <> deg[j] + d then return false; fi;
    od; od;
    return true;
end;;

# --- [cell 67, code] ---
Verify("L1 has degree (1,0)",  SQG_gradedOK(L1, [1,0]));
Verify("L2 has degree (0,1)",  SQG_gradedOK(L2, [0,1]));
Verify("L12 has degree (1,1)", SQG_gradedOK(L12, [1,1]));

# --- [cell 68, code] ---
# The top element x2 x12 x1 (degree 4) acts as E_{8,1}.
Ltop := L2 * L12 * L1;;
E81  := NullMat(8, 8);;  E81[8][1] := 1;;
Verify("L_{x2 x12 x1} = E_{8,1}", IsZero(Ltop - E81));

#############################################################################
##  [cell 69, markdown]
##
## ## 14. Closed formulas in $\mathbb Q(q_{12})$
##
## Writing $q=q_{12}$ and using $x_1x_{12}=-q\,x_{12}x_1$, $x_{12}x_2=-q\,x_2x_{12}$, $x_1x_2=x_{12}+q\,x_2x_1$ and
## $x_1x_2x_{12}=-q^2\,x_2x_{12}x_1$, the nonzero entries (row, column) are:
##
## $$L_{x_1}:\quad (2,1)=1,\ \ (4,3)=1,\ \ (5,3)=q,\ \ (6,4)=-q,\ \ (6,5)=1,\ \ (8,7)=-q^2,$$
## $$L_{x_2}:\quad (3,1)=1,\ \ (5,2)=1,\ \ (7,4)=1,\ \ (8,6)=1,$$
## $$L_{x_{12}}:\quad (4,1)=1,\ \ (6,2)=1,\ \ (7,3)=-q,\ \ (8,5)=-q .$$
##
## ($L_{x_2}$ does not depend on $q$.) The next cell builds these matrices *symbolically* and compares
## them with the ones computed by Gröbner bases — this is an equality of matrices over $\mathbb Q(q_{12})$, so it proves the
## formulas for all values of $q_{12}$ at once.
#############################################################################

# --- [cell 70, code] ---
# Closed formulas (hand derivation) for a parameter value or indeterminate qq.
SQG_ClosedL1 := function(qq)
    local L;
    L := NullMat(8, 8) * One(qq);
    L[2][1] := One(qq);   
    L[4][3] := One(qq);   
    L[5][3] := qq;
    L[6][4] := -qq;       
    L[6][5] := One(qq);   
    L[8][7] := -qq^2;
    return L;
end;;

# --- [cell 71, code] ---
SQG_ClosedL2 := function(qq)
    local L;
    L := NullMat(8, 8) * One(qq);
    L[3][1] := One(qq);   
    L[5][2] := One(qq);   
    L[7][4] := One(qq);   
    L[8][6] := One(qq);
    return L;
end;;

# --- [cell 72, code] ---
SQG_ClosedL12 := function(qq)
    local L;
    L := NullMat(8, 8) * One(qq);
    L[4][1] := One(qq);   
    L[6][2] := One(qq);   
    L[7][3] := -qq;       
    L[8][5] := -qq;
    return L;
end;;

# --- [cell 73, code] ---
verif1 := IsZero(SQG_ClosedL1(q12)  - L1);;
Verify("closed form of L_x1  = computed L_x1", verif1);

# --- [cell 74, code] ---
verif2 := IsZero(SQG_ClosedL2(q12)  - L2);;
Verify("closed form of L_x2  = computed L_x2", verif2);

# --- [cell 75, code] ---
verif3 := IsZero(SQG_ClosedL12(q12) - L12);;
Verify("closed form of L_x12 = computed L_x12", verif3);

#############################################################################
##  [cell 76, markdown]
##
## ### The regular representation
##
## Since $e_j=e_j\cdot 1$, the first column of $L_{e_i}$ is the coordinate vector of $e_i$ itself. Therefore the map $x\mapsto L_x$ from
## $\mathcal B(V)$ to $\mathrm{Mat}_8(\mathbb Q(q_{12}))$ is injective (the regular representation is **faithful**), and it is an algebra homomorphism
## because multiplication is associative. The cell below verifies both statements on the whole PBW basis: $L_{e_i}L_{e_j}=\sum_k c_{ij}^k L_{e_k}$ whenever $e_ie_j=\sum_k c_{ij}^k e_k$.
#############################################################################

# --- [cell 77, code] ---
# Matrices of all eight PBW elements.
Lall := List(pbw, e -> LeftMat(A, e, pbw));;

# Faithfulness: the first column of L_{e_i} is the i-th unit vector.
Verify("first column of L_{e_i} is e_i (faithful)",
       IsZero(List(Lall, M -> List(M, row -> row[1])) - IdentityMat(8)));

# --- [cell 78, code] ---
# Homomorphism: L_{e_i} * L_{e_j} = sum_k c_k L_{e_k}  
# where  e_i e_j = sum_k c_k e_k.
SQG_LinComb := function(coeffs, mats)
    return Sum([1..Length(mats)], k -> coeffs[k] * mats[k]);
end;;

# --- [cell 79, code] ---
Pinv := CoordMat(A, pbw)^-1;;
homOK := true;;
for i in [1..8] do
    for j in [1..8] do
        # coordinates of e_i e_j in the PBW basis
        coeffs := NormalCoords(A, SQG_MulPoly(pbw[i], pbw[j])) * Pinv;     
        homOK  := homOK and IsZero( Lall[i]*Lall[j] - SQG_LinComb(coeffs, Lall) );
    od;
od;
Verify("L_{e_i} L_{e_j} = L_{e_i e_j} for all 64 pairs (homomorphism)", homOK);

#############################################################################
##  [cell 80, markdown]
##
## ## 15. Plugging in a value of $q_{12}$
##
## When a numerical value is needed there are two equivalent ways; the cell below does both and checks that they agree.
##
## 1. **Specialize the generic matrices.** `SQG_SpecializeMat(M, val)` substitutes `q12 = val` in every entry. This is instantaneous and is
##    what you normally want. It refuses $q_{12}=0$ (then $q_{21}=-1/q_{12}$ does not exist) and reports a pole if an entry has one.
## 2. **Recompute from scratch at the value.** `RunPipeline(val)` runs relations → Gröbner basis → PBW matrices over $\mathbb Q$ with
##    $q_{12}=$`val` and $q_{21}=-1/$`val`. It is slower but needs no theory about specialization: it is an independent check.
##
## Both work for any nonzero rational `val`; for $q_{12}$ a root of unity (e.g. a primitive cube root) call `RunPipeline` with an element of `CF(3)`
## (i.e. `E(3)`) and the same code applies.
#############################################################################

# --- [cell 81, code] ---
# Value of a scalar f in Q(q12) at q12 = val  (entries that are already numbers are returned unchanged).
SQG_SpecializeScalar := function(f, val)
    local num, den;
    if not IsRationalFunction(f) then
        return f;
    fi;
    num := Value(NumeratorOfRationalFunction(f),   [ q12 ], [ val ]);
    den := Value(DenominatorOfRationalFunction(f), [ q12 ], [ val ]);
    if IsZero(den) then
        Error("q12 = ", val, " is a pole of the entry ", f);
    fi;
    return num / den;
end;;

# --- [cell 82, code] ---
# Matrix over Q(q12)  ->  matrix over Q (or CF(n)) at q12 = val.
SQG_SpecializeMat := function(M, val)
    if IsZero(val) then
          Error("q12 must be nonzero, because q21 = -1/q12");
    fi;
    return List(M, row -> List(row, f -> SQG_SpecializeScalar(f, val)));
end;;

# --- [cell 83, code] ---
# The whole computation (relations, Groebner basis, PBW matrices) for a numerical value q of q12.
RunPipeline := function(q)
    local rl,
          GBq,
          Bq,
          Aq,
          pb,
          M1,
          M2;
    rl  := SQG_RelsOf(q);
    # Quotient data, built inline (same three GBNP calls as in section 8).
    GBq := SGrobner(rl);
    Bq  := List(BaseQA(GBq, 2, 0), p -> p[1][1]);
    Aq  := rec( GB := GBq, B := Bq, dim := DimQA(GBq, 2), one := One(q) );
    pb  := SQG_PBWBasis(q);
    M1  := LeftMat(Aq, x1, pb);
    M2  := LeftMat(Aq, x2, pb);
    return rec( A := Aq, pbw := pb, L1 := M1, L2 := M2, L12 := M1*M2 - q*M2*M1 );
end;;

# --- [cell 84, code] ---
# Example: q12 = 3  (then q21 = -1/3).
Print("L_x1 at q12 = 3:\n");   Display(SQG_SpecializeMat(L1, 3));
Print("\nL_x12 at q12 = 3:\n"); Display(SQG_SpecializeMat(L12, 3));

# --- [cell 85, code] ---
# Cross-check: specialization of the generic matrices = computation from scratch, for several values of q12.
for val in [ 3, 1, 2, -1, 5/7, -3/2 ] do
    R  := RunPipeline(val);
    ok := R.A.dim = 8
          and SQG_SpecializeMat(L1,  val) = R.L1
          and SQG_SpecializeMat(L2,  val) = R.L2
          and SQG_SpecializeMat(L12, val) = R.L12
          and R.L1 = SQG_ClosedL1(val) 
          and R.L2 = SQG_ClosedL2(val) 
          and R.L12 = SQG_ClosedL12(val);
    Print("  q12 = ", val, 
          ",  q21 = ", -1/val, 
          ":  dim = ", R.A.dim, 
          ",  specialization = recomputation = closed form: ", ok, 
          "\n");
    if not ok then 
        Error("cross-check failed for q12 = ", val); 
    fi;
od;

#############################################################################
##  [cell 86, markdown]
##
## ## 16. Using another basis (change of basis)
##
## To get the matrices in a different basis, build a list of 8 polynomials (GBNP format) and call `LeftMat`.
## As an example we use the PBW basis in the *other* order, $x_1^a\,x_{12}^b\,x_2^c$, $(a,b,c)\in\{0,1\}^3$ in lexicographic order
## (this is the order that appears in the written notes), and also the basis of normal monomials.
##
## If $C$ is the matrix with $e'_i=\sum_j C_{ij}\,e_j$ (rows = coordinates of the new basis in the old one) and $T=C^{\mathsf T}$, then
## $$L'_x=T^{-1}\,L_x\,T .$$
## The cell checks this similarity formula, so you can move matrices between bases without recomputing them.
#############################################################################

# --- [cell 87, code] ---
# The PBW basis in the order x1^a x12^b x2^c  (a,b,c in {0,1}, lexicographic).
pbw2 := [ one,                                  # 1
          x2,                                   # x2
          x12,                                  # x12
          SQG_MulPoly(x12, x2),                 # x12 x2
          x1,                                   # x1
          SQG_MulPoly(x1, x2),                  # x1 x2
          SQG_MulPoly(x1, x12),                 # x1 x12
          SQG_MulPoly(SQG_MulPoly(x1, x12), x2) # x1 x12 x2
        ];;

# --- [cell 88, code] ---
pbw2Names := [ 
      "1", 
      "x2", 
      "x12", 
      "x12x2", 
      "x1", 
      "x1x2", 
      "x1x12", 
      "x1x12x2"
];;

# --- [cell 89, code] ---
Print("det of the change of basis from normal monomials: ", DeterminantMat(CoordMat(A, pbw2)), "\n");
Print("Basis order: ", pbw2Names, "\n");

# --- [cell 90, code] ---
L1b := LeftMat(A, x1, pbw2);;
L2b := LeftMat(A, x2, pbw2);;
Print("\nNonzero entries of L_x1 in this basis:\n");
SQG_ShowNonzero(L1b);
Print("Nonzero entries of L_x2 in this basis:\n");
SQG_ShowNonzero(L2b);

# --- [cell 91, code] ---
# Similarity:  L' = T^-1 L T  with T = C^t  and  C = P2 * P^-1  
# (rows = coordinates of the new basis in the board PBW basis).
C := CoordMat(A, pbw2) * CoordMat(A, pbw)^-1;;
T := TransposedMat(C);;
Verify("L_x1' = T^-1 L_x1 T", IsZero(L1b - T^-1 * L1 * T));
Verify("L_x2' = T^-1 L_x2 T", IsZero(L2b - T^-1 * L2 * T));

# --- [cell 92, code] ---
# The basis of normal monomials itself (here the change-of-basis matrix is the identity).
Bpolys := List(A.B, m -> [ [ m ], [ 1 ] ]);;
LB1 := LeftMat(A, x1, Bpolys);;
LB2 := LeftMat(A, x2, Bpolys);;
Print("Basis of normal monomials: ", A.B, "\n");
Print("\nNonzero entries of L_x1 in the normal-monomial basis (note the Laurent entry in L_x2):\n");  
SQG_ShowNonzero(LB1);
Print("Nonzero entries of L_x2 in the normal-monomial basis:\n");  SQG_ShowNonzero(LB2);

#############################################################################
##  [cell 93, markdown]
##
## ## 17. The Verma module: $y_1$, $y_2$, $K_i$ and $y_{\mathrm{top}}x_{\mathrm{top}}$
##
## The Verma module of weight $\beta$ is $\mathsf V(\beta)=\mathcal B(V)\otimes\Bbbk_\beta$, with basis $e_j\otimes v$ ($e_j$ the PBW basis, $v=1\otimes 1$ the top vector).
##
## * $x_i$ acts by left multiplication: the matrices $L_{x_i}$ of §12 (they do not depend on $\beta$).
## * $K_i$ acts on $e\otimes v$ of $\mathbb Z^2$-degree $d=(d_1,d_2)$ by the scalar
##   $\kappa_i\prod_j(q_{ij}q_{ji})^{d_j}$, where $\kappa_i=\kappa_{i,\beta}=\chi_i(u)\lambda(g_i)$ is the scalar by which $K_i$ acts on $v$.
##   Here $q_{11}^2=q_{22}^2=1$ and $q_{12}q_{21}=-1$, so $K_1=\kappa_1\,\mathrm{diag}\big((-1)^{d_2}\big)$ and $K_2=\kappa_2\,\mathrm{diag}\big((-1)^{d_1}\big)$.
## * $y_i$ is determined by $y_iv=0$ and the cross relations $\;y_ix_j=q_{ji}\,x_jy_i+\delta_{i,j}(1-K_i)\;$, $\;K_ix_j=q_{ij}q_{ji}\,x_jK_i$. Unwinding them on a word $a_1\cdots a_n$:
## $$y_i(a_1\cdots a_n\,v)=\sum_{k:\ a_k=i}\Big(\prod_{m<k}q_{a_m,i}\Big)\Big(1-\kappa_i\prod_{m>k}q_{i,a_m}q_{a_m,i}\Big)\;a_1\cdots\widehat{a_k}\cdots a_n\,v .$$
##
## $\kappa_1,\kappa_2$ are two **more indeterminates**: the field of coefficients is now $\mathbb Q(q_{12},\kappa_1,\kappa_2)$, so one computation covers every weight.
## `SQG_YAction(i, p)` applies the formula to a polynomial, and `YMat(A, i, basis)` gives the matrix of $y_i$ in `basis` (column convention of §4).
#############################################################################

# --- [cell 94, code] ---
# kappa_i = scalar by which K_i acts on the top vector v  
# (kappa_{i,beta} = chi_i(u) * lambda(g_i)).
kappa1 := Indeterminate(Rationals, "kappa1");;
kappa2 := Indeterminate(Rationals, "kappa2");;
kappa  := [ kappa1, kappa2 ];;

# --- [cell 95, code] ---
# Action of y_i on a polynomial p (applied to the top vector v): 
# formula in the text above.
SQG_YAction := function(i, p)
    local mons, cfs, m, w, k, pre, suf;
    mons := [];  cfs := [];
    for m in [1..Length(p[1])] do
        w := p[1][m];
        for k in [1..Length(w)] do
            if w[k] = i then
                # y_i passes x_j: factor q_{j,i}
                pre := Product(w{[1..k-1]},          j -> qmat[j][i]);      
                # K_i passes x_j: factor q_ij q_ji
                suf := Product(w{[k+1..Length(w)]},  j -> qmat[i][j] * qmat[j][i]);
                # delete the letter a_k
                Add(mons, Concatenation(w{[1..k-1]}, w{[k+1..Length(w)]}));             
                Add(cfs,  p[2][m] * pre * (1 - kappa[i] * suf));
            fi;
        od;
    od;
    if mons = [] then return [ [], [] ]; fi;
    return [ mons, cfs ];
end;;

# --- [cell 96, code] ---
# Matrix of y_i on V(beta) in the given basis of B(V).
YMat := function(A, i, basis)
    local Pinv;
    Pinv := CoordMat(A, basis)^-1;
    return TransposedMat( List(basis, e -> NormalCoords(A, SQG_YAction(i, e)) * Pinv) );
end;;

# --- [cell 97, code] ---
Y1 := YMat(A, 1, pbw);;
Y2 := YMat(A, 2, pbw);;

# --- [cell 98, code] ---
Print("Nonzero entries of Y_1 (symbolic kappa1, q12):\n");
SQG_ShowNonzero(Y1);

# --- [cell 99, code] ---
Print("Nonzero entries of Y_2:\n");
SQG_ShowNonzero(Y2);

#############################################################################
##  [cell 100, markdown]
##
## ### Checks: the module structure
##
## * `SQG_YAction` is **well defined** on $\mathcal B(V)$: it sends every element of the Gröbner basis (the relations) to $0$ modulo the ideal.
## * the cross relations hold **as matrices**: $Y_iL_{x_j}-q_{ji}L_{x_j}Y_i=\delta_{i,j}(1-K_i)$ (with $K_i$ the diagonal matrices above);
## * $Y_i^2=0$, and $Y_i$ lowers the $\mathbb Z^2$-degree by $e_i$.
#############################################################################

# --- [cell 101, code] ---
# K_i: diagonal matrices, kappa_i * prod_j (q_ij q_ji)^(d_j) on the vector of degree d.
Kmat := List([1,2], i -> DiagonalMat(List(deg, d -> kappa[i] * Product([1,2], j -> (qmat[i][j]*qmat[j][i])^d[j]))));;

# --- [cell 102, code] ---
Print("K_1 = kappa1 * diag", List(deg, d -> (-1)^d[2]), "\n");
Print("K_2 = kappa2 * diag", List(deg, d -> (-1)^d[1]), "\n");

# --- [cell 103, code] ---
Verify("y_i is well defined: it maps the relations (Groebner basis) to 0",
       ForAll(A.GB, g -> ForAll([1,2], i -> IsZero(NormalCoords(A, SQG_YAction(i, g))))));

# --- [cell 104, code] ---
Lx   := [ L1, L2 ];;
Ymat := [ Y1, Y2 ];;
Id8  := IdentityMat(8) * One(q12);;
Kd := function(i, j) 
           if i = j then 
               return 1; 
           fi; 
               return 0; 
end;;

# --- [cell 105, code] ---
for i in [1,2] do
    for j in [1,2] do
        condition:= Ymat[i]*Lx[j] - 
                    qmat[j][i]*Lx[j]*Ymat[i] - 
                    Kd(i,j)*(Id8 - Kmat[i]);;
        Verify(
             Concatenation("y", String(i), 
                           " x", String(j), 
                           " - q", String(j), String(i),
                           " x", String(j), 
                           " y", String(i), 
                           " = delta (1 - K", String(i), ")"),
               IsZero(condition));
    od;
od;

# --- [cell 106, code] ---
Verify("Y1^2 = 0", IsZero(Y1^2));
Verify("Y2^2 = 0", IsZero(Y2^2));
Verify("Y1 has degree (-1,0)", SQG_gradedOK(Y1, [-1,0]));
Verify("Y2 has degree (0,-1)", SQG_gradedOK(Y2, [0,-1]));

#############################################################################
##  [cell 107, markdown]
##
## ## 18. The top vector: $y_{\mathrm{top}}x_{\mathrm{top}}$ and the weights where it vanishes
##
## With $x_{\mathrm{top}}=x_2x_{12}x_1$ (the element of degree 4, §13) and $y_{\mathrm{top}}=y_2y_{12}y_1$, $y_{12}=y_1y_2-q_{12}\,y_2y_1$,
## $$y_{\mathrm{top}}\,x_{\mathrm{top}}\,v=c(\beta)\,v,\qquad c(\beta)\in\mathbb Q(q_{12},\kappa_1,\kappa_2).$$
## In matrix terms $Y_{\mathrm{top}}X_{\mathrm{top}}=c\,E_{1,1}$, because $X_{\mathrm{top}}=E_{8,1}$ and $Y_{\mathrm{top}}$ sends $e_8$ to $c\,e_1$ and everything else to $0$.
##
## Since $\mathcal B(V)$ is a Frobenius algebra and $\mathcal B(\overline V)^4=\Bbbk\,y_{\mathrm{top}}$, the Verma module is simple **iff $c(\beta)\neq0$** (see the written notes).
## The cell checks that the braided commutator $y_{12}=y_1y_2-q_{12}y_2y_1$ really satisfies $Y_{12}^2=0$ (other candidate coefficients are tested too), that $Y_{\mathrm{top}}=Y_2Y_1Y_2Y_1$ (because $Y_1^2=Y_2^2=0$, so the coefficient in $y_{12}$ does not matter here), and computes $c$.
#############################################################################

# --- [cell 108, code] ---
# Which coefficient c makes
# Y12 = Y1 Y2 - c Y2 Y1  satisfy Y12^2 = 0 ?
for cand in [ q12, q21, 1/q12, 1/q21 ] do
    condition := IsZero((Y1*Y2 - cand*Y2*Y1)^2);;
    Print("  c = ", cand, ":   Y12^2 = 0 is ", condition, "\n");
od;

# --- [cell 109, code] ---
Y12 := Y1*Y2 - q12*Y2*Y1;;
condition := IsZero(Y12^2);;
Verify("Y12 = Y1 Y2 - q12 Y2 Y1  satisfies  Y12^2 = 0", condition);

# --- [cell 110, code] ---
Ytop := Y2 * Y12 * Y1;;
Verify("Y_top = Y2 Y12 Y1 = Y2 Y1 Y2 Y1  (since Y1^2 = Y2^2 = 0)", IsZero(Ytop - Y2*Y1*Y2*Y1));
Verify("the only nonzero entry of Y_top is (1,8)",
       Filtered(Cartesian([1..8], [1..8]), p -> not IsZero(Ytop[p[1]][p[2]])) = [ [1,8] ]);

# --- [cell 111, code] ---
Xtop := L2 * L12 * L1;;                 # = E_{8,1}
YX   := Ytop * Xtop;;
cc   := Ytop[1][8];;                    # the scalar c(beta):  Y_top X_top = c E_{1,1}
E11  := NullMat(8, 8);;  E11[1][1] := 1;;
Verify("Y_top X_top = c * E_{1,1}", IsZero(YX - cc * E11));

# --- [cell 112, code] ---
# Factorization:  c = -2 q12^-2 (1 - kappa1)(1 - kappa2)(1 + kappa1 kappa2).
R3 := PolynomialRing(Rationals, [ q12, kappa1, kappa2 ]);;
Print("\nDenominator of c: ", DenominatorOfRationalFunction(cc), "\n");
Print("Numerator of c factors as: ", Factors(R3, NumeratorOfRationalFunction(cc)), "\n");
Verify("c = -2 q12^-2 (1-kappa1)(1-kappa2)(1+kappa1 kappa2)",
       IsZero(cc + 2 * q12^-2 * (1 - kappa1) * (1 - kappa2) * (1 + kappa1*kappa2)));

#############################################################################
##  [cell 113, markdown]
##
## ### Weights where $c(\beta)$ vanishes, and the simple quotient
##
## $c(\beta)=-2\,q_{12}^{-2}\,(1-\kappa_1)(1-\kappa_2)(1+\kappa_1\kappa_2)$ is nonzero (in characteristic $\neq2$) exactly when
## $$\kappa_1\neq1,\qquad\kappa_2\neq1,\qquad\kappa_1\kappa_2\neq-1 ,$$
## and then $\mathsf V(\beta)$ is simple of dimension $8$. Otherwise the simple quotient $\mathsf L(\beta)$ is smaller. The cell below substitutes
## numerical values $(q_{12},\kappa_1,\kappa_2)$ into the matrices (`SQG_SpecializeAt`) and computes the Hilbert series of $\mathsf L(\beta)$: its degree $-k$ part has dimension equal to the rank of the matrix of top components $(Y_{u_1}\cdots Y_{u_k})_{1,j}$, over all words $u$ of length $k$ and all basis vectors $e_j$ of degree $k$ (this is the Shapovalov form restricted to degree $k$).
#############################################################################

# --- [cell 114, code] ---
# Substitute numerical values for the indeterminates in a matrix over Q(q12, kappa1, kappa2).
SQG_SpecializeAt := function(M, vals)
    local f;
    f := function(x)
        local num, den;
        if not IsRationalFunction(x) then
            return x;
        fi;
        num := Value(NumeratorOfRationalFunction(x),   [ q12, kappa1, kappa2 ], vals);
        den := Value(DenominatorOfRationalFunction(x), [ q12, kappa1, kappa2 ], vals);
        if IsZero(den) then
            Error("a pole at the values ", vals);
        fi;
        return num / den;
    end;
    return List(M, row -> List(row, f));
end;;

# --- [cell 115, code] ---
# Hilbert series of the simple quotient L(beta): rank of the top components in each degree.
SQG_SimpleHilbert := function(vals)
    local Yn, 
           h,
           k,
           cols,
           rows,
           u,
           W,
           i;
    Yn := [ SQG_SpecializeAt(Y1, vals), SQG_SpecializeAt(Y2, vals) ];
    h  := [];
    for k in [0..4] do
        cols := Filtered([1..8], j -> deg[j][1] + deg[j][2] = k);       # basis vectors of degree k
        rows := [];
        for u in Tuples([1,2], k) do
            W := IdentityMat(8);
            for i in u do W := W * Yn[i]; od;                           # Y_{u1} ... Y_{uk}
            Add(rows, W[1]{cols});                                      # component on the top vector v
        od;
        Add(h, RankMat(rows));
    od;
    return h;
end;;

# --- [cell 116, code] ---
# Examples (q12 = 2).  Each line: (kappa1, kappa2), the value of c, the Hilbert series and dimension of L(beta).
Print("   kappa1  kappa2        c     Hilbert series of L   dim\n");
for kk in [ [2,3], [-1,-1], [-1,3], [1,3], [2,1], [2,-1/2], [3,-1/3], [1,-1], [-1,1], [1,1] ] do
    vals := [ 2, kk[1], kk[2] ];
    cval := SQG_SpecializeAt([[cc]], vals)[1][1];
    h    := SQG_SimpleHilbert(vals);
    Print(String(kk[1], 8), String(kk[2], 8), String(cval, 10), "      ", h, "   ", Sum(h), "\n");
od;

#############################################################################
##  [cell 117, markdown]
##
## Reading the table (the sample values are one for each possible situation; $c\neq0$ gives the full Verma module, dimension $8$):
##
## | condition on $(\kappa_1,\kappa_2)$ | $c(\beta)$ | Hilbert series of $\mathsf L(\beta)$ | $\dim$ |
## |---|---|---|---|
## | $\kappa_1\ne1,\ \kappa_2\ne1,\ \kappa_1\kappa_2\ne-1$ | $\ne0$ | $[1,2,2,2,1]$ | 8 |
## | $\kappa_1=1,\ \kappa_2\ne1,\ \kappa_2\neq-1$ (or $\kappa_2=1,\ \kappa_1\neq1,-1$) | $0$ | $[1,1,1,1]$ | 4 |
## | $\kappa_1\kappa_2=-1,\ \kappa_1\ne1,\ \kappa_2\ne1$ | $0$ | $[1,2,1]$ | 4 |
## | $\kappa_1=1,\ \kappa_2=-1$ (or $\kappa_1=-1,\ \kappa_2=1$) | $0$ | $[1,1,1]$ | 3 |
## | $\kappa_1=\kappa_2=1$ | $0$ | $[1]$ | 1 |
##
## The three conditions $\kappa_1=1$, $\kappa_2=1$, $\kappa_1\kappa_2=-1$ never hold all at once. Each one corresponds to a positive root ($\alpha_1$, $\alpha_2$, $\alpha_1+\alpha_2$)
## and to a singular vector of the Verma module in degree $(1,0)$, $(0,1)$, $(1,1)$ respectively.
#############################################################################

#############################################################################
##  [cell 118, markdown]
##
## ## 19. Adapting the notebook to another Nichols algebra
##
## Nothing above is specific to dimension 8 except the relations and the PBW list. To compute the regular representation of another
## finite-dimensional algebra $\mathbb Q(q)\langle x_1,\dots,x_n\rangle/I$:
##
## 1. put the indeterminate(s) and the braiding matrix in §5 (e.g. a second indeterminate with `Indeterminate(Rationals, "q")`, constrained by the Cartan/Heckenberger condition for the algebra you want);
## 2. replace `SQG_RelsOf` by the defining relations (as GBNP polynomials, using `SQG_MulPoly`);
## 3. build the record `A` inline, as in §8: `GB := SGrobner(rels);`, `B := List(BaseQA(GB, n, 0), p -> p[1][1]);`, `A := rec( GB := GB, B := B, dim := DimQA(GB, n), one := One(q) );` (the dimension must be finite);
## 4. choose a basis (`A.B` works; a PBW list is nicer) and call `LeftMat(A, x, basis)` for each generator $x$.
##
## For skew derivations, the Nichols-ideal check of §7 works for any diagonal braiding matrix `qm` via `SQG_SkewDer(i, p, qm)`.
## Cases that need a coefficient field other than $\mathbb Q(q_{12})$ (roots of unity: `CF(n)`, or finite fields) also run through the same functions as long as the coefficients support
## `*` and `^-1`.
#############################################################################

#############################################################################
##  [cell 119, markdown]
##
##
## ### Quick reference
##
## | function | purpose |
## |---|---|
## | `SQG_MulPoly(p, r)`, `SQG_PolyEqual(p, r)` | product / equality of GBNP polynomials |
## | `SQG_RelsOf(q)`, `SQG_PBWBasis(q)` | relations and PBW basis for the parameter value `q` |
## | `SGrobner`, `BaseQA`, `DimQA` (GBNP) | Gröbner basis, normal monomials and dimension, bundled inline into the record `A := rec( GB, B, dim, one )` (§8) |
## | `NormalCoords(A, p)` | coordinates of `p` in the normal monomials |
## | `CoordMat(A, basis)` | change-of-basis matrix from the normal monomials to `basis` |
## | `LeftMat(A, x, basis)` | matrix of $y\mapsto xy$, $y\mapsto yx$ (column convention) |
## | `RightMat(A, x, basis)` |                                                           |
## | `SQG_SpecializeMat(M, val)` | substitute `q12 = val` in a matrix over $\mathbb Q(q_{12})$ |
## | `RunPipeline(val)` | recompute everything from scratch at `q12 = val` |
## | `SQG_SkewDer(i, p, qm)` | skew derivation $\partial_i$ for the braiding matrix `qm` |
## | `SQG_ShowNonzero(M)` | print the nonzero entries of a matrix |
## | `SQG_YAction(i, p)`, `YMat(A, i, basis)` | action and matrix of $y_i$ on the Verma module (symbolic $\kappa_1,\kappa_2$) |
## | `SQG_SpecializeAt(M, vals)` | substitute numerical values of $(q_{12},\kappa_1,\kappa_2)$ in a matrix |
## | `SQG_SimpleHilbert(vals)` | Hilbert series of the simple quotient $\mathsf L(\beta)$ for numerical values |
#############################################################################
