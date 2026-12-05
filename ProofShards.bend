import Base

# Splits LAWS.bend and PROOF.bend into N shards, so that `bend PROOF.bend
# --verdict` (one process, one core) runs as N processes at once:
#
#   bend ProofShards.bend LAWS PROOF N I laws    > shard I's LAWS.bend
#   bend ProofShards.bend LAWS PROOF N I proof   > shard I's PROOF.bend
#   bend ProofShards.bend LAWS PROOF N I names   > the laws shard I proves
#
# I counts from 1. A shard's LAWS.bend is LAWS.bend with only its laws (every
# import, def and comment kept, in order); its PROOF.bend is PROOF.bend with only
# the proofs of those laws, each with the helper defs written just above it
# (ru_order's pf.*). Every law of LAWS.bend is in exactly one shard, chosen
# from LAWS.bend itself, so a law with no proof still fails in its shard, and a
# proof of no law stays in every shard, as in the whole file. So all N shards
# print ALL PROOFS CHECK under --verdict exactly when the whole PROOF.bend does.
# Shards are balanced by the lines of their proofs, heaviest first.

# what a top-level item is
type Ik is Data:
  IHead{}
  ILaw{}
  IOther{}

# an item: its kind, its law's name ("" if none), its lines
type Item is Data:
  Item{k: Ik, name: String, text: List<&2, String>}

# where a PROOF.bend item goes: every shard, or its law's
type Home is Data:
  HAll{}
  HLaw{name: String}


# the reading state: lead, the comments and blank lines since the last item
# (reversed); the kind and name of the item being read; its lines (reversed);
# the items read (reversed)
type St is Data:
  St{lead: List<&2, String>, k: Ik, n: String, cur: List<&2, String>, acc: List<&2, Item>}

# an item of PROOF.bend and its home
type IH is Data:
  IH{i: Item, h: Home}

# walking PROOF.bend from the end: the home of the proof below, what is done
type HS is Data:
  HS{nxt: Home, acc: List<&2, IH>}

# finding the lightest bin: the next bin's number, the lightest's, its load
type LS is Data:
  LS{i: Nat, bi: Nat, bl: Nat}

# a weight (or shard) and a law's name
type WN is Data:
  WN{w: Nat, n: String}

# ---------------------------------------------------------------- reading

def file.text.fin(p: File & Result<&1, &1, U32 & String, String>) -> IO(String):
  match p:
    case (f, Done{t}):
      do IO<String>:
        File.close(f)
        return t
    case (f, Fail{_}):
      do IO<String>:
        File.close(f)
        return ""

def file.text.go(r: Result<&1, &1, U32 & String, File>) -> IO(String):
  match r:
    case Done{f}:
      do IO<String>:
        p : File & Result<&1, &1, U32 & String, String> <- File.read(f, 67108864)
        file.text.fin(p)
    case Fail{_}:
      IO.pure(String, "")

def file.text(path: String) -> IO(String):
  do IO<String>:
    r : Result<&1, &1, U32 & String, File> <- File.open(path, "r")
    file.text.go(r)

# ---------------------------------------------------------------- items

# ---------------------------------------------------------------- items

def is.stop(+c: Char) -> Bool:
  Bool.or(Char.is_eq(c, ':'), Char.is_eq(c, '('))

# a name: the characters up to ':' or '('
def name.go(cs: List<&2, Char>) -> List<&2, Char>:
  match cs:
    case Nil{}:
      Nil{}
    case +c <> t:
      Bool.pick(List<&2, Char>, is.stop(c), Nil{}, c <> name.go(t))

def name.after(+l: String, +n: Nat) -> String:
  String.from_list(name.go(String.to_list(String.drop(l, n))))

def cls.pick(e: Bool, s: Bool, t: Bool, h: Bool) -> Nat:
  match e s t h:
    case False{} False{} False{} False{}:
      2n
    case False{} False{} False{} True{}:
      1n
    case _ _ _ _:
      0n

# 0: body (blank or indented), 1: top-level comment, 2: top-level line
def cls(+l: String) -> Nat:
  cls.pick(String.is_empty(l), String.starts_with(l, " "), String.starts_with(l, "\t"), String.starts_with(l, "#"))

def kind.pick(isl: Bool, prf: Bool, imp: Bool) -> Ik:
  match isl prf imp:
    case True{} _ _:
      ILaw{}
    case False{} True{} _:
      ILaw{}
    case False{} False{} True{}:
      IHead{}
    case False{} False{} False{}:
      IOther{}

def kind.of(+l: String) -> Ik:
  kind.pick(String.starts_with(l, "law "), String.starts_with(l, "def Laws."), String.starts_with(l, "import "))

def name.pick(+l: String, isl: Bool, prf: Bool) -> String:
  match isl prf:
    case True{} _:
      name.after(l, 4n)
    case False{} True{}:
      name.after(l, 9n)
    case False{} False{}:
      ""

def name.of(+l: String) -> String:
  name.pick(l, String.starts_with(l, "law "), String.starts_with(l, "def Laws."))

# the item being read, its lines reversed (Nil: none), onto the items
def flush(+k: Ik, +n: String, +cur: List<&2, String>, +acc: List<&2, Item>) -> List<&2, Item>:
  match cur:
    case Nil{}:
      acc
    case _:
      Item{k, n, List.reverse(&2, String, cur)} <> acc

# the reading state: lead, the comments and blank lines since the last item
# (reversed); the kind and name of the item being read; its lines (reversed);
# the items read (reversed)
def step.body(+l: String, +lead: List<&2, String>, +k: Ik, +n: String, +cur: List<&2, String>, +acc: List<&2, Item>) -> St:
  match cur:
    case Nil{}:
      St{l <> lead, k, n, Nil{}, acc}
    case _:
      St{lead, k, n, l <> cur, acc}

def step.cls(+c: Nat, +l: String, +lead: List<&2, String>, +k: Ik, +n: String, +cur: List<&2, String>, +acc: List<&2, Item>) -> St:
  match c:
    case 0n:
      step.body(l, lead, k, n, cur, acc)
    case 1n:
      St{l <> lead, k, n, Nil{}, flush(k, n, cur, acc)}
    case _:
      St{Nil{}, kind.of(l), name.of(l), l <> lead, flush(k, n, cur, acc)}

def step(+l: String, st: St) -> St:
  match st:
    case St{+lead, +k, +n, +cur, +acc}:
      step.cls(cls(l), l, lead, k, n, cur, acc)

# what is left after the last item is one more (comments, blank lines)
def items.end(+lead: List<&2, String>, +acc: List<&2, Item>) -> List<&2, Item>:
  match lead:
    case Nil{}:
      List.reverse(&2, Item, acc)
    case _:
      List.reverse(&2, Item, Item{IOther{}, "", List.reverse(&2, String, lead)} <> acc)

def items.fin(st: St) -> List<&2, Item>:
  match st:
    case St{+lead, +k, +n, +cur, +acc}:
      items.end(lead, flush(k, n, cur, acc))

def items.go(ls: List<&2, String>, +st: St) -> List<&2, Item>:
  match ls:
    case Nil{}:
      items.fin(st)
    case +l <> t:
      items.go(t, step(l, st))

# a file's lines, by a loop (String.lines recurses once per character, and a
# 58 KB PROOF.bend overflows the stack); no last empty line for the final \n
type Ln is Data:
  Ln{cur: List<&2, Char>, acc: List<&2, String>}

def line.of(+cur: List<&2, Char>) -> String:
  String.from_list(List.reverse(&2, Char, cur))

def lines.nl(+cur: List<&2, Char>, +acc: List<&2, String>, nl: Bool, +c: Char) -> Ln:
  match nl:
    case True{}:
      Ln{Nil{}, line.of(cur) <> acc}
    case False{}:
      Ln{c <> cur, acc}

def lines.step(+c: Char, st: Ln) -> Ln:
  match st:
    case Ln{+cur, +acc}:
      lines.nl(cur, acc, Char.is_eq(c, '\n'), c)

def lines.end(st: Ln) -> List<&2, String>:
  match st:
    case Ln{Nil{}, +acc}:
      List.reverse(&2, String, acc)
    case Ln{+cur, +acc}:
      List.reverse(&2, String, line.of(cur) <> acc)

def lines.go(s: String, +st: Ln) -> List<&2, String>:
  match s:
    case SNil{}:
      lines.end(st)
    case SCon{+c, t}:
      lines.go(t, lines.step(c, st))

def lines(+s: String) -> List<&2, String>:
  lines.go(s, Ln{Nil{}, Nil{}})

def items(+s: String) -> List<&2, Item>:
  items.go(lines(s), St{Nil{}, IOther{}, "", Nil{}, Nil{}})

def item.k(+i: Item) -> Ik:
  match i:
    case Item{+k, _, _}:
      k

def item.name(+i: Item) -> String:
  match i:
    case Item{_, +n, _}:
      n

def item.text(+i: Item) -> List<&2, String>:
  match i:
    case Item{_, _, +t}:
      t

# ---------------------------------------------------------------- homes

# PROOF.bend's items with their homes: a proof is its law's; a def or comment
# above it, back to the proof before, is the same law's (ru_order's pf.*);
# imports, and what follows the last proof, are every shard's. Walked from
# the end, nxt is the home of the proof below.
def homes.step(+i: Item, +k: Ik, +nxt: Home, +acc: List<&2, IH>) -> HS:
  match k:
    case ILaw{}:
      HS{HLaw{item.name(i)}, IH{i, HLaw{item.name(i)}} <> acc}
    case IHead{}:
      HS{nxt, IH{i, HAll{}} <> acc}
    case IOther{}:
      HS{nxt, IH{i, nxt} <> acc}

def homes.at(+i: Item, st: HS) -> HS:
  match st:
    case HS{+nxt, +acc}:
      homes.step(i, item.k(i), nxt, acc)

def homes.snd(st: HS) -> List<&2, IH>:
  match st:
    case HS{_, +acc}:
      acc

def homes.rev(its: List<&2, Item>, +st: HS) -> List<&2, IH>:
  match its:
    case Nil{}:
      homes.snd(st)
    case +i <> t:
      homes.rev(t, homes.at(i, st))

def homes(+its: List<&2, Item>) -> List<&2, IH>:
  homes.rev(List.reverse(&2, Item, its), HS{HAll{}, Nil{}})

# ---------------------------------------------------------------- shards

def law.names.one(+k: Ik, +n: String, +rest: List<&2, String>) -> List<&2, String>:
  match k:
    case ILaw{}:
      n <> rest
    case _:
      rest

def law.names(its: List<&2, Item>) -> List<&2, String>:
  match its:
    case Nil{}:
      Nil{}
    case +i <> t:
      law.names.one(item.k(i), item.name(i), law.names(t))

def home.is(+h: Home, +n: String) -> Bool:
  match h:
    case HLaw{+m}:
      String.eq(m, n)
    case HAll{}:
      False{}

def ih.item(+p: IH) -> Item:
  match p:
    case IH{+i, _}:
      i

def ih.home(+p: IH) -> Home:
  match p:
    case IH{_, +h}:
      h

# the lines of the proof of law n, with its defs
def weight(hs: List<&2, IH>, +n: String) -> Nat:
  match hs:
    case Nil{}:
      0n
    case +p <> t:
      Nat.add(Bool.pick(Nat, home.is(ih.home(p), n), List.length(&2, String, item.text(ih.item(p))), 0n), weight(t, n))

def weights(ns: List<&2, String>, +hs: List<&2, IH>) -> List<&2, WN>:
  match ns:
    case Nil{}:
      Nil{}
    case +n <> t:
      WN{weight(hs, n), n} <> weights(t, hs)

def fst(+p: WN) -> Nat:
  match p:
    case WN{+w, _}:
      w

def snd(+p: WN) -> String:
  match p:
    case WN{_, +n}:
      n

# insert, heaviest first (ties keep LAWS.bend's order)
def ins(+x: WN, ys: List<&2, WN>) -> List<&2, WN>:
  match ys:
    case Nil{}:
      [x]
    case +y <> +t:
      Bool.pick(List<&2, WN>, Nat.is_lt(fst(y), fst(x)), x <> y <> t, y <> ins(x, t))

def sort(xs: List<&2, WN>) -> List<&2, WN>:
  match xs:
    case Nil{}:
      Nil{}
    case +x <> t:
      ins(x, sort(t))

# the bins seen (from 1), the lightest so far and its load
def lightest.at(+l: Nat, st: LS) -> LS:
  match st:
    case LS{+i, +bi, +bl}:
      Bool.pick(LS, Nat.is_lt(l, bl), LS{1n+i, i, l}, LS{1n+i, bi, bl})

def lightest.bi(st: LS) -> Nat:
  match st:
    case LS{_, +bi, _}:
      bi

def lightest.go(ls: List<&2, Nat>, +st: LS) -> Nat:
  match ls:
    case Nil{}:
      lightest.bi(st)
    case +l <> t:
      lightest.go(t, lightest.at(l, st))

def lightest(+ls: List<&2, Nat>) -> Nat:
  match ls:
    case Nil{}:
      1n
    case +l <> t:
      lightest.go(t, LS{2n, 1n, l})

def bump(ls: List<&2, Nat>, +i: Nat, +j: Nat, +w: Nat) -> List<&2, Nat>:
  match ls:
    case Nil{}:
      Nil{}
    case +l <> t:
      Bool.pick(Nat, Nat.is_eq(i, j), Nat.add(l, w), l) <> bump(t, i, 1n+j, w)

def zeros(n: Nat) -> List<&2, Nat>:
  match n:
    case 0n:
      Nil{}
    case 1n+p:
      0n <> zeros(p)

# greedy: each law, heaviest first, to the lightest shard (a law costs its
# lines and 20 more, for what every law costs to state and check)
def assign(ws: List<&2, WN>, +loads: List<&2, Nat>) -> List<&2, WN>:
  match ws:
    case Nil{}:
      Nil{}
    case +x <> t:
      +b = lightest(loads)
      WN{b, snd(x)} <> assign(t, bump(loads, b, 1n, Nat.add(fst(x), 20n)))

# the shard of law n (0: no law of LAWS.bend has that name)
def shard.of(as: List<&2, WN>, +n: String) -> Nat:
  match as:
    case Nil{}:
      0n
    case +p <> t:
      Bool.pick(Nat, String.eq(snd(p), n), fst(p), shard.of(t, n))

def keep.law(+as: List<&2, WN>, +i: Nat, +k: Ik, +n: String) -> Bool:
  match k:
    case ILaw{}:
      Nat.is_eq(shard.of(as, n), i)
    case _:
      True{}

# a proof of no law of LAWS.bend stays everywhere, as in the whole file
def keep.proof.at(+i: Nat, +s: Nat) -> Bool:
  match s:
    case 0n:
      True{}
    case _:
      Nat.is_eq(s, i)

def keep.proof(+as: List<&2, WN>, +i: Nat, +h: Home) -> Bool:
  match h:
    case HAll{}:
      True{}
    case HLaw{+n}:
      keep.proof.at(i, shard.of(as, n))

def out.laws(its: List<&2, Item>, +as: List<&2, WN>, +i: Nat) -> List<&2, String>:
  match its:
    case Nil{}:
      Nil{}
    case +it <> t:
      +r = out.laws(t, as, i)
      Bool.pick(List<&2, String>, keep.law(as, i, item.k(it), item.name(it)), List.append(&2, String, item.text(it), r), r)

def out.proof(hs: List<&2, IH>, +as: List<&2, WN>, +i: Nat) -> List<&2, String>:
  match hs:
    case Nil{}:
      Nil{}
    case +p <> t:
      +r = out.proof(t, as, i)
      Bool.pick(List<&2, String>, keep.proof(as, i, ih.home(p)), List.append(&2, String, item.text(ih.item(p)), r), r)

def out.names(as: List<&2, WN>, +i: Nat) -> List<&2, String>:
  match as:
    case Nil{}:
      Nil{}
    case +p <> t:
      +r = out.names(t, i)
      Bool.pick(List<&2, String>, Nat.is_eq(fst(p), i), snd(p) <> r, r)

# ---------------------------------------------------------------- main

def digit(+c: Char) -> Nat:
  U32.to_nat((Char.to_u32(c) - 48 : U32))

def nat.go(cs: List<&2, Char>, +acc: Nat) -> Nat:
  match cs:
    case Nil{}:
      acc
    case +c <> t:
      nat.go(t, Nat.add(Nat.mul(acc, 10n), digit(c)))

def nat.of(+s: String) -> Nat:
  nat.go(String.to_list(s), 0n)

# one line at a time, so no output is one big string
def out.print(ls: List<&2, String>) -> IO(Unit):
  match ls:
    case Nil{}:
      IO.pure(Unit, Unit{})
    case +l <> t:
      do IO<Unit>:
        IO.print(l)
        out.print(t)

def out.which(+li: List<&2, Item>, +hs: List<&2, IH>, +as: List<&2, WN>, +i: Nat, isl: Bool, isp: Bool) -> List<&2, String>:
  match isl isp:
    case True{} _:
      out.laws(li, as, i)
    case False{} True{}:
      out.proof(hs, as, i)
    case False{} False{}:
      out.names(as, i)

def out.pick(+what: String, +li: List<&2, Item>, +hs: List<&2, IH>, +as: List<&2, WN>, +i: Nat) -> List<&2, String>:
  out.which(li, hs, as, i, String.eq(what, "laws"), String.eq(what, "proof"))

def run(+lawsf: String, +prooff: String, +n: Nat, +i: Nat, +what: String) -> IO(Unit):
  do IO<Unit>:
    lt : String <- file.text(lawsf)
    pt : String <- file.text(prooff)
    +li : List<&2, Item> = items(lt)
    +hs : List<&2, IH> = homes(items(pt))
    +as : List<&2, WN> = assign(sort(weights(law.names(li), hs)), zeros(n))
    out.print(out.pick(what, li, hs, as, i))

def args.main(argv: List<String>) -> IO(Unit):
  match argv:
    case _ <> a <> b <> c <> d <> e <> Nil{}:
      run(a, b, nat.of(c), nat.of(d), e)
    case _:
      do IO<Unit>:
        IO.print("usage: bend ProofShards.bend LAWS PROOF N I laws|proof|names")
        IO.exit(2)

def main() -> IO(Unit):
  do IO<Unit>:
    argv : List<String> <- IO.args()
    args.main(argv)
