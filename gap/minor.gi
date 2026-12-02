#############################################################################
##
##  minor.gi
##  Copyright (C) 2026                                    Heloise Conolly
##
##  Licensing information can be found in the README file of this package.
##
#############################################################################
##

BindGlobal("DIGRAPHS_IsTopologicalMinor", function(super, sub)
  local outG, outH, n, k, outS, inDegS, outDegH, inDegH, DomSeq, inH, adj,
        placed, order, pos, todo, best, bestScore, score, a, b, p, v, w,
        reach, r, x, y, stack, used, f, Place, Route, Walk;

  if IsMultiDigraph(sub) then
    ErrorNoReturn("IsDigraphTopologicalMinor: <sub> must not have ",
                  "multiple edges");
  fi;
  
  if DigraphNrVertices(sub) > DigraphNrVertices(super) then
    return false;   # a top. minor of a graph G can't have more vertices than G
  fi;
  if IsAcyclicDigraph(super) and not IsAcyclicDigraph(sub) then
    return false;   # a cycle (or loop) in sub would give a cycle in super
  fi;
  if IsPlanarDigraph(super) and not IsPlanarDigraph(sub) then
    return false;   # subdivisions of non-planar graphs are non-planar
  fi;
  if IsOuterPlanarDigraph(super) and not IsOuterPlanarDigraph(sub) then
    return false;
  fi;

  outG := OutNeighbours(super);
  outH := OutNeighbours(sub);
  n := Length(outG);
  k := Length(outH);
  if k = 0 then return true; fi;
  if n < k then return false; fi;

  # multiple edges in super cannot help a simple sub
  outS := List(outG, DuplicateFreeList);
  inDegS := ListWithIdenticalEntries(n, 0);
  for a in [1 .. n] do
    for b in outS[a] do
      inDegS[b] := inDegS[b] + 1;
    od;
  od;

  inH := List([1 .. k], i -> []);
  for a in [1 .. k] do
    for b in outH[a] do
      Add(inH[b], a);
    od;
  od;
  outDegH := List(outH, Length);
  inDegH := List(inH, Length);

  DomSeq := function(x, y)
      local sx, sy;
      sx := Reversed(SortedList(x));
      sy := Reversed(SortedList(y));
      return ForAll([1 .. Length(sx)], i -> sx[i] <= sy[i]);
    end;
    if not DomSeq(outDegH, List(outS, Length)) then return false; fi;
    if not DomSeq(inDegH, inDegS) then return false; fi;
    if not DomSeq(List([1 .. k], i -> outDegH[i] + inDegH[i]),
                  List([1 .. n], i -> Length(outS[i]) + inDegS[i])) then
      return false;
  fi;

  # order the vertices of sub: most connections to placed vertices first
  adj := List([1 .. k], v -> Union(outH[v], inH[v]));
  placed := ListWithIdenticalEntries(k, false);
  order := [];
  for p in [1 .. k] do
    best := fail;
    bestScore := [-1, -1];
    for v in [1 .. k] do
      if not placed[v] then
        score := [Number(adj[v], w -> placed[w]),
                  outDegH[v] + inDegH[v]];
        if best = fail or score > bestScore then
          best := v;
          bestScore := score;
        fi;
      fi;
    od;
    order[p] := best;
    placed[best] := true;
  od;
  pos := [];
  for p in [1 .. k] do pos[order[p]] := p; od;

  # todo[p]: the edges of sub to route once the p-th vertex is placed
  todo := List([1 .. k], i -> []);
  for a in [1 .. k] do
    for b in outH[a] do
      Add(todo[Maximum(pos[a], pos[b])], [a, b]);
    od;
  od;

  reach := [];   # reach[x][y] = true iff there is a path of length >= 1 from x to y
  for x in [1 .. n] do
    r := BlistList([1 .. n], []);
    stack := ShallowCopy(outS[x]);
    while not IsEmpty(stack) do
      y := Remove(stack);
      if not r[y] then
        r[y] := true;
        Append(stack, outS[y]);
      fi;
    od;
    reach[x] := r;
  od;

  used := ListWithIdenticalEntries(n, false);
  f := ListWithIdenticalEntries(k, fail);

  # choose the image of the p-th vertex of sub
  Place := function(p)
    local v, x;
    if p > k then return true; fi;
    v := order[p];
    for x in [1 .. n] do
      if not used[x] and Length(outS[x]) >= outDegH[v]
          and inDegS[x] >= inDegH[v] then
        f[v] := x;
        used[x] := true;
        if Route(p, 1) then return true; fi;
        used[x] := false;
        f[v] := fail;
      fi;
    od;
    return false;
  end;

  # route the i-th pending edge after placing the p-th vertex
  Route := function(p, i)
    local e, s, t;
    if i > Length(todo[p]) then return Place(p + 1); fi;
    e := todo[p][i];
    s := f[e[1]];
    t := f[e[2]];
    if not reach[s][t] then return false; fi;
    # a direct edge is always the best way to realise this edge
    if t in outS[s] then return Route(p, i + 1); fi;
    return Walk(p, i, s, t);
  end;

  # enumerate simple paths from cur to t through unused vertices
  Walk := function(p, i, cur, t)
    local y;
    for y in outS[cur] do
      if y = t then
        if Route(p, i + 1) then return true; fi;
      elif not used[y] and reach[y][t] then
        used[y] := true;
        if Walk(p, i, y, t) then return true; fi;
        used[y] := false;
      fi;
    od;
    return false;
  end;

  return Place(1);
end);

InstallMethod(IsDigraphTopologicalMinor, 
"for a digraph and a digraph without multiple edges",
[IsDigraph, IsDigraph], DIGRAPHS_IsTopologicalMinor);

BindGlobal("DIGRAPHS_IsMinor", function(super, sub)
  local outG, outH, inH, n, k, mH, outDegH, inDegH, adj, placed, order, pos,
        outTo, inFrom, p, v, w, a, b, s, z, stack, best, bestScore, score,
        seen, P0, outS, hcomp, nh, hnv, hne, Quotient, Embeds, CompOK, Dom,
        Search;

  outH := OutNeighbours(sub);
  k := Length(outH);
  for v in [1 .. k] do
    if v in outH[v] or Length(outH[v]) <> Length(Set(outH[v])) then
      ErrorNoReturn("IsDigraphMinor: <sub> must not have loops or ",
                    "multiple edges");
    fi;
  od;
  n := DigraphNrVertices(super);
  if k = 0 then return true; fi;
  if n < k then return false; fi;

  # loops and multiple edges in super cannot help a simple sub
  outS := OutNeighbours(super);
  outG := List([1 .. n], i -> Difference(Set(outS[i]), [i]));

  inH := List([1 .. k], i -> []);
  for a in [1 .. k] do
    for b in outH[a] do Add(inH[b], a); od;
  od;
  mH := Sum(outH, Length);
  outDegH := List(outH, Length);
  inDegH := List(inH, Length);

  # matching order for sub: most connections to placed vertices first
  adj := List([1 .. k], v -> Union(outH[v], inH[v]));
  placed := ListWithIdenticalEntries(k, false);
  order := [];
  for p in [1 .. k] do
    best := fail;
    bestScore := [-1, -1];
    for v in [1 .. k] do
      if not placed[v] then
        score := [Number(adj[v], w -> placed[w]), outDegH[v] + inDegH[v]];
        if best = fail or score > bestScore then
          best := v;
          bestScore := score;
        fi;
      fi;
    od;
    order[p] := best;
    placed[best] := true;
  od;
  pos := [];
  for p in [1 .. k] do pos[order[p]] := p; od;
  outTo := List([1 .. k], p -> Filtered(outH[order[p]], w -> pos[w] < p));
  inFrom := List([1 .. k], p -> Filtered(inH[order[p]], w -> pos[w] < p));

  # weak components of sub: number of vertices and edges of each
  hcomp := ListWithIdenticalEntries(k, 0);
  nh := 0;
  for s in [1 .. k] do
    if hcomp[s] = 0 then
      nh := nh + 1;
      hcomp[s] := nh;
      stack := [s];
      while Length(stack) > 0 do
        z := Remove(stack);
        for w in adj[z] do
          if hcomp[w] = 0 then
            hcomp[w] := nh;
            Add(stack, w);
          fi;
        od;
      od;
    fi;
  od;
  hnv := ListWithIdenticalEntries(nh, 0);
  hne := ListWithIdenticalEntries(nh, 0);
  for s in [1 .. k] do
    hnv[hcomp[s]] := hnv[hcomp[s]] + 1;
    hne[hcomp[s]] := hne[hcomp[s]] + outDegH[s];
  od;

  # quotient of super by a partition P of its vertices into parts
  Quotient := function(P)
    local owner, i, x, outQ, inDegQ, inQ, j;
    owner := [];
    for i in [1 .. Length(P)] do
      for x in P[i] do owner[x] := i; od;
    od;
    outQ := List([1 .. Length(P)], i ->
              Difference(Set(List(Concatenation(List(P[i], x -> outG[x])),
                                  y -> owner[y])), [i]));
    inDegQ := ListWithIdenticalEntries(Length(P), 0);
    inQ := List([1 .. Length(P)], i -> []);
    for i in [1 .. Length(P)] do
      for j in outQ[i] do
        inDegQ[j] := inDegQ[j] + 1;
        Add(inQ[j], i);
      od;
    return [outQ, inDegQ, Sum(outQ, Length), inQ];
    od;
  end;

  # is there an injective edge-preserving map from sub into the quotient?
  Embeds := function(outQ, inDegQ)
    local f, used, Rec, q;
    q := Length(outQ);
    used := ListWithIdenticalEntries(q, false);
    f := [];
    Rec := function(p)
      local v, x, ok, w;
      if p > k then return true; fi;
      v := order[p];
      for x in [1 .. q] do
        if not used[x] and Length(outQ[x]) >= outDegH[v]
            and inDegQ[x] >= inDegH[v] then
          ok := true;
          for w in outTo[p] do
            if not f[w] in outQ[x] then ok := false; break; fi;
          od;
          if ok then
            for w in inFrom[p] do
              if not x in outQ[f[w]] then ok := false; break; fi;
            od;
          fi;
          if ok then
            used[x] := true;
            f[v] := x;
            if Rec(p + 1) then return true; fi;
            used[x] := false;
          fi;
        fi;
      od;
      return false;
    end;
    return Rec(1);
  end;

  # Contraction only merges adjacent parts, so the weak components of the
  # quotient never merge. Each weak component of sub must therefore fit
  # (enough vertices and enough edges) inside some component of the quotient.
  CompOK := function(outQ, inQ)
    local q, comp, nc, s, z, w, stack, nv, ne, j;
    q := Length(outQ);
    comp := ListWithIdenticalEntries(q, 0);
    nc := 0;
    for s in [1 .. q] do
      if comp[s] = 0 then
        nc := nc + 1;
        comp[s] := nc;
        stack := [s];
        while Length(stack) > 0 do
          z := Remove(stack);
          for w in outQ[z] do
            if comp[w] = 0 then comp[w] := nc; Add(stack, w); fi;
          od;
          for w in inQ[z] do
            if comp[w] = 0 then comp[w] := nc; Add(stack, w); fi;
          od;
        od;
      fi;
    od;
    nv := ListWithIdenticalEntries(nc, 0);
    ne := ListWithIdenticalEntries(nc, 0);
    for s in [1 .. q] do
      nv[comp[s]] := nv[comp[s]] + 1;
      ne[comp[s]] := ne[comp[s]] + Length(outQ[s]);
    od;
    for j in [1 .. nh] do
      if not ForAny([1 .. nc], c -> nv[c] >= hnv[j] and ne[c] >= hne[j]) then
        return false;
      fi;
    od;
    return true;
  end;

  Dom := function(outQ, inQ, a, b)
    local w;
    for w in outQ[a] do
      if w <> b and not w in outQ[b] then return false; fi;
    od;
    for w in inQ[a] do
      if w <> b and not w in inQ[b] then return false; fi;
    od;
    return true;
  end;

  Search := function(P)
    local qt, outQ, inQ, q, pairs, pr, P2, i, x, key, h;
    qt := Quotient(P);
    outQ := qt[1];
    inQ := qt[4];
    if qt[3] < mH then return false; fi;        # contraction never adds edges
    if not CompOK(outQ, inQ) then return false; fi;
    if Embeds(outQ, qt[2]) then return true; fi;
    q := Length(P);
    if q <= k then return false; fi;
    # pairs of adjacent parts (an edge in either direction)
    pairs := Set(Concatenation(List([1 .. q], i ->
               List(outQ[i], j -> [Minimum(i, j), Maximum(i, j)]))));
    for pr in pairs do
      if Dom(outQ, inQ, pr[1], pr[2]) or Dom(outQ, inQ, pr[2], pr[1]) then
        continue;
      fi;
      P2 := Concatenation(P{Difference([1 .. q], pr)},
                          [Union(P[pr[1]], P[pr[2]])]);
      Sort(P2);
      # key for this partition: the index of the part containing each vertex
      key := ListWithIdenticalEntries(n, 0);
      for i in [1 .. Length(P2)] do
        for x in P2[i] do key[x] := i; od;
      od;
      # hash the key to a bucket; the full key is compared inside the bucket
      h := 1;
      for i in [1 .. n] do
        h := (h * 31 + key[i]) mod 1000003;
      od;
      h := h + 1;
      if not IsBound(seen[h]) then
        seen[h] := [key];
      elif key in seen[h] then
        continue;
      else
        Add(seen[h], key);
      fi;
      if Search(P2) then return true; fi;
    od;
    return false;
  end;

  seen := [];
  P0 := List([1 .. n], i -> [i]);
  return Search(P0);
end);

InstallMethod(IsDigraphMinor,
"for a digraph and a digraph without loops or multiple edges",
[IsDigraph, IsDigraph], DIGRAPHS_IsMinor);