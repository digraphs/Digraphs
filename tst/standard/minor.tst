#############################################################################
##
#W  standard/minor.tst
#Y  Copyright (C) 2026                                  Heloise Conolly
##
##  Licensing information can be found in the README file of this package.
##
#############################################################################
##

# Checking for minor
gap> C3 := CycleDigraph(3);
<immutable cycle digraph with 3 vertices>
gap> C5 := CycleDigraph(5);
<immutable cycle digraph with 5 vertices>
gap> IsDigraphMinor(C5, C3);
true
gap> S := CompleteBipartiteDigraph(1, 5);
<immutable complete bipartite digraph with bicomponent sizes 1 and 5>
gap> v := DigraphNC([[]]);
<immutable empty digraph with 1 vertex>
gap> IsDigraphMinor(S, v);
true
gap> K3 := CompleteDigraph(3);
<immutable complete digraph with 3 vertices>
gap> K5 := CompleteDigraph(5);
<immutable complete digraph with 5 vertices>
gap> IsDigraphMinor(K3, K5);
false
gap> IsDigraphMinor(K5, K3);
true
gap> H := DigraphNC([[2, 3], [3], []]);
<immutable digraph with 3 vertices, 3 edges>
gap> G := DigraphNC([[2, 4], [3], [2, 4], []]);
<immutable digraph with 4 vertices, 5 edges>
gap> IsDigraphMinor(G, H);
true

# Checking for topological minor
gap> # H: 4-vertex directed out-star (1 -> 2, 1 -> 3, 1 -> 4)
gap> H := Digraph([[2, 3, 4], [], [], []]);
<immutable digraph with 4 vertices, 3 edges>
gap> # G: 7-vertex out-branching with paths 1->2->5, 1->3->6, 1->4->7,
gap> # plus extra arc 2->3
gap> G := DigraphNC([[2, 3, 4], [3, 5], [6], [7], [], [], []]);
<immutable digraph with 7 vertices, 7 edges>
gap> IsDigraphTopologicalMinor(G, H);
true
gap> C2 := CycleDigraph(2);
<immutable cycle digraph with 2 vertices>
gap> C6 := CycleDigraph(6);
<immutable cycle digraph with 6 vertices>
gap> IsDigraphTopologicalMinor(C6, C2);
true
gap> IsDigraphTopologicalMinor(C2, C6);
false
gap> P2 := DigraphNC([[2], []]);
<immutable digraph with 2 vertices, 1 edge>
gap> P5 := DigraphNC([[2], [3], [4], [5], []]);
<immutable digraph with 5 vertices, 4 edges>
gap> IsDigraphTopologicalMinor(P5, P2);
true
gap> C4 := CycleDigraph(4);
<immutable cycle digraph with 4 vertices>
gap> outstar4 := DigraphNC([[2, 3, 4], [], [], []]);
<immutable digraph with 4 vertices, 3 edges>
gap> IsDigraphTopologicalMinor(C4, outstar4);
false

gap> DIGRAPHS_StopTest();
gap> STOP_TEST("Digraphs package: standard/minor.tst", 0);