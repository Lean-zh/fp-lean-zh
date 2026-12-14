module
public import VersoManual
import FPLeanZh.Examples

open Verso.Genre Manual
open Verso.Code.External

open FPLeanZh

set_option verso.exampleProject "../examples"
set_option verso.exampleModule "Examples.MonadTransformers.Do"


#doc (Manual) "更多 do 的特性" =>
%%%
file := "Do"
tag := "more-do-features"
%%%

-- More do Features

-- Lean's {kw}`do`-notation provides a syntax for writing programs with monads that resembles imperative programming languages.
-- In addition to providing a convenient syntax for programs with monads, {kw}`do`-notation provides syntax for using certain monad transformers.

Lean 的 {kw}`do`-标记为使用单子编写程序提供了一种类似命令式编程语言的语法。
除了为使用单子的程序提供方便的语法外，{kw}`do`-标记还提供了使用某些单子转换器的语法。

-- # Single-Branched {kw}`if`
# 单分支 {kw}`if`
%%%
tag := "single-branched-if"
%%%

-- When working in a monad, a common pattern is to carry out a side effect only if some condition is true.
-- For instance, {anchorName countLettersModify (module := Examples.MonadTransformers.Defs)}`countLetters` contains a check for vowels or consonants, and letters that are neither have no effect on the state.
-- This is captured by having the {kw}`else` branch evaluate to {anchorTerm countLettersModify (module := Examples.MonadTransformers.Defs)}`pure ()`, which has no effects:

在单子中工作时，一种常见的模式是只有当某些条件为真时才执行副作用。
例如，{anchorName countLettersModify (module := Examples.MonadTransformers.Defs)}`countLetters` 包含对元音或辅音的检查，而两者都不是的字母对状态没有影响。
通过将 {kw}`else` 分支设置为 {anchorTerm countLettersModify (module := Examples.MonadTransformers.Defs)}`pure ()`，可以达成这一目的，因为它不会产生任何影响：

```anchor countLettersModify (module := Examples.MonadTransformers.Defs)
def countLetters (str : String) : StateT LetterCounts (Except Err) Unit :=
  let rec loop (chars : List Char) := do
    match chars with
    | [] => pure ()
    | c :: cs =>
      if c.isAlpha then
        if vowels.contains c then
          modify fun st => {st with vowels := st.vowels + 1}
        else if consonants.contains c then
          modify fun st => {st with consonants := st.consonants + 1}
        else -- modified or non-English letter
          pure ()
      else throw (.notALetter c)
      loop cs
  loop str.toList
```

-- When an {kw}`if` is a statement in a {kw}`do`-block, rather than being an expression, then {anchorTerm countLettersModify (module:=Examples.MonadTransformers.Defs)}`else pure ()` can simply be omitted, and Lean inserts it automatically.
-- The following definition of {anchorName countLettersNoElse}`countLetters` is completely equivalent:

如果 {kw}`if` 是一个 {kw}`do` 块中的语句，而不是一个表达式，那么 {anchorTerm countLettersModify (module:=Examples.MonadTransformers.Defs)}`else pure ()` 可以直接省略，Lean 会自动插入它。
下面的 {anchorName countLettersNoElse}`countLetters` 定义完全等价：

```anchor countLettersNoElse
def countLetters (str : String) : StateT LetterCounts (Except Err) Unit :=
  let rec loop (chars : List Char) := do
    match chars with
    | [] => pure ()
    | c :: cs =>
      if c.isAlpha then
        if vowels.contains c then
          modify fun st => {st with vowels := st.vowels + 1}
        else if consonants.contains c then
          modify fun st => {st with consonants := st.consonants + 1}
      else throw (.notALetter c)
      loop cs
  loop str.toList
```
-- A program that uses a state monad to count the entries in a list that satisfy some monadic check can be written as follows:

使用状态单子计算列表中满足某种单子检查的条目的程序，可以写成下面这样：

```anchor count
def count [Monad m] [MonadState Nat m] (p : α → m Bool) : List α → m Unit
  | [] => pure ()
  | x :: xs => do
    if ← p x then
      modify (· + 1)
    count p xs
```

-- Similarly, {lit}`if not E1 then STMT...` can instead be written {lit}`unless E1 do STMT...`.
-- The converse of {anchorName count}`count` that counts entries that don't satisfy the monadic check can be written by replacing {kw}`if` with {kw}`unless`:

同样，{lit}`if not E1 then STMT...` 可以写成 {lit}`unless E1 do STMT...` 。
{anchorName count}`count` 的相反（计算不满足单子检查的条目），的可以用 {kw}`unless` 代替 {kw}`if`：

```anchor countNot
def countNot [Monad m] [MonadState Nat m] (p : α → m Bool) : List α → m Unit
  | [] => pure ()
  | x :: xs => do
    unless ← p x do
      modify (· + 1)
    countNot p xs
```

-- Understanding single-branched {kw}`if` and {kw}`unless` does not require thinking about monad transformers.
-- They simply replace the missing branch with {anchorTerm count}`pure ()`.
-- The remaining extensions in this section, however, require Lean to automatically rewrite the {kw}`do`-block to add a local transformer on top of the monad that the {kw}`do`-block is written in.

理解单分支的 {kw}`if` 和 {kw}`unless` 不需要考虑单子转换器。
它们只需用 {anchorTerm count}`pure ()` 替换缺失的分支。
然而，本节中的其余扩展要求 Lean 自动重写 {kw}`do` 块，以便在写入 {kw}`do` 块的单子上添加一个局部转换器。

-- # Early Return
# 提前返回
%%%
tag := "early-return"
%%%

-- The standard library contains a function {anchorName findHuh}`List.find?` that returns the first entry in a list that satisfies some check.
-- A simple implementation that doesn't make use of the fact that {anchorName findHuh}`Option` is a monad loops over the list using a recursive function, with an {kw}`if` to stop the loop when the desired entry is found:

标准库中有一个函数 {anchorName findHuh}`List.find?`，用于返回列表中满足某些检查条件的第一个条目。
一个简单的实现并没有利用 {anchorName findHuh}`Option` 是一个单子的事实，而是使用一个递归函数在列表中循环，并使用 {kw}`if` 在找到所需条目时停止循环：

```anchor findHuhSimple
def List.find? (p : α → Bool) : List α → Option α
  | [] => none
  | x :: xs =>
    if p x then
      some x
    else
      find? p xs
```

-- Imperative languages typically sport the {kw}`return` keyword that aborts the execution of a function, immediately returning some value to the caller.
-- In Lean, this is available in {kw}`do`-notation, and {kw}`return` halts the execution of a {kw}`do`-block, with {kw}`return`'s argument being the value returned from the monad.
-- In other words, {anchorName findHuhFancy}`List.find?` could have been written like this:

命令式语言通常会使用 {kw}`return` 关键字来终止函数的执行，并立即将某个值返回给调用者。
在 Lean 中，这个关键字在 {kw}`do`-标记中可用，{kw}`return` 停止了一个 {kw}`do` 块的执行，且 {kw}`return` 的参数是从单子返回的值。
换句话说，{anchorName findHuhFancy}`List.find?` 可以这样写：

```anchor findHuhFancy
def List.find? (p : α → Bool) : List α → Option α
  | [] => failure
  | x :: xs => do
    if p x then return x
    find? p xs
```

-- Early return in imperative languages is a bit like an exception that can only cause the current stack frame to be unwound.
-- Both early return and exceptions terminate execution of a block of code, effectively replacing the surrounding code with the thrown value.
-- Behind the scenes, early return in Lean is implemented using a version of {anchorName runCatch}`ExceptT`.
-- Each {kw}`do`-block that uses early return is wrapped in an exception handler (in the sense of the function {anchorName MonadExcept (module:=Examples.MonadTransformers.Defs)}`tryCatch`).
-- Early returns are translated to throwing the value as an exception, and the handlers catch the thrown value and return it immediately.
-- In other words, the {kw}`do`-block's original return value type is also used as the exception type.

在命令式语言中，提前返回有点像异常，只能导致当前堆栈帧被释放。
提前返回和异常都会终止代码块的执行，实际上是用抛出的值替换周围的代码。
在幕后，Lean 中的提前返回是使用 {anchorName runCatch}`ExceptT` 的一个版本实现的。
每个使用提前返回的 {kw}`do` 块都被包裹在一个异常处理程序中（在函数 {anchorName MonadExcept (module:=Examples.MonadTransformers.Defs)}`tryCatch` 的意义上）。
提前返回被转换为将值作为异常抛出，处理程序捕获抛出的值并立即返回。
换句话说，{kw}`do` 块的原始返回值类型也被用作异常类型。

-- Making this more concrete, the helper function {anchorName runCatch}`runCatch` strips a layer of {anchorName runCatch}`ExceptT` from the top of a monad transformer stack when the exception type and return type are the same:

具体来说，当异常类型和返回类型相同时，辅助函数 {anchorName runCatch}`runCatch` 会从单子转换器堆栈的顶部剥离一层 {anchorName runCatch}`ExceptT`：

```anchor runCatch
def runCatch [Monad m] (action : ExceptT α m α) : m α := do
  match ← action with
  | Except.ok x => pure x
  | Except.error x => pure x
```
-- The {kw}`do`-block in {anchorName findHuh}`List.find?` that uses early return is translated to a {kw}`do`-block that does not use early return by wrapping it in a use of {anchorName desugaredFindHuh}`runCatch`, and replacing early returns with {anchorName desugaredFindHuh}`throw`:

{anchorName findHuh}`List.find?` 中使用提前返回的 {kw}`do` 块被转换为不使用提前返回的 {kw}`do` 块，方法是将其包裹在 {anchorName desugaredFindHuh}`runCatch` 的使用中，并用 {anchorName desugaredFindHuh}`throw` 替换提前返回：

```anchor desugaredFindHuh
def List.find? (p : α → Bool) : List α → Option α
  | [] => failure
  | x :: xs =>
    runCatch do
      if p x then throw x else pure ()
      monadLift (find? p xs)
```

-- Another situation in which early return is useful is command-line applications that terminate early if the arguments or input are incorrect.
-- Many programs begin with a section that validates arguments and inputs before proceeding to the main body of the program.
-- The following version of {ref "running-a-program"}[the greeting program {lit}`hello-name`] checks that no command-line arguments were provided:

另一种提前返回很有用的情况是命令行应用程序，如果参数或输入不正确，程序会提前终止。
许多程序在进入程序主体之前，都会先验证参数和输入。
下面这个版本的 {ref "running-a-program"}[问候程序 {lit}`hello-name`] 检查是否提供了命令行参数：

```anchor main (module := EarlyReturn)
def main (argv : List String) : IO UInt32 := do
  let stdin ← IO.getStdin
  let stdout ← IO.getStdout
  let stderr ← IO.getStderr

  unless argv == [] do
    stderr.putStrLn s!"Expected no arguments, but got {argv.length}"
    return 1

  stdout.putStrLn "How would you like to be addressed?"
  stdout.flush

  let name := (← stdin.getLine).trimAscii
  if name.isEmpty then
    stderr.putStrLn s!"No name provided"
    return 1

  stdout.putStrLn s!"Hello, {name}!"

  return 0
```
-- Running it with no arguments and typing the name {lit}`David` yields the same result as the previous version:

不带参数运行它并输入名字 {lit}`David` 会产生与前一个版本相同的结果：

```interaction «early-return» "early-return"
{ command := "lean", args := #["--run", "EarlyReturn.lean"],
  script := #[
    .expect "How would you like to be addressed?",
    .send "David",
    .expect "Hello, David!",
    .exitCode 0] }
---
$ lean --run EarlyReturn.lean
< How would you like to be addressed?
> David
< Hello, David!
```

-- Providing the name as a command-line argument instead of an answer causes an error:

将名字作为命令行参数而不是回答提供会导致错误：

```interaction «early-return» "early-return"
{ command := "lean", args := #["--run", "EarlyReturn.lean", "David"],
  script := #[
    .expect "Expected no arguments, but got 1",
    .exitCode 1] }
---
$ lean --run EarlyReturn.lean David
< Expected no arguments, but got 1
```

-- And providing no name causes the other error:

不提供名字会导致另一个错误：

```interaction «early-return» "early-return"
{ command := "lean", args := #["--run", "EarlyReturn.lean"],
  script := #[
    .expect "How would you like to be addressed?",
    .send "",
    .expect "No name provided",
    .exitCode 1] }
---
$ lean --run EarlyReturn.lean
< How would you like to be addressed?
>
< No name provided
```

-- The program that uses early return avoids needing to nest the control flow, as is done in this version that does not use early return:

使用提前返回的程序避免了嵌套控制流，而不使用提前返回的版本则需要这样做：
```anchor nestedmain (module := EarlyReturn)
def main (argv : List String) : IO UInt32 := do
  let stdin ← IO.getStdin
  let stdout ← IO.getStdout
  let stderr ← IO.getStderr

  if argv != [] then
    stderr.putStrLn s!"Expected no arguments, but got {argv.length}"
    pure 1
  else
    stdout.putStrLn "How would you like to be addressed?"
    stdout.flush

    let name := (← stdin.getLine).trimAscii
    if name.isEmpty then
      stderr.putStrLn s!"No name provided"
      pure 1
    else
      stdout.putStrLn s!"Hello, {name}!"
      pure 0
```

-- One important difference between early return in Lean and early return in imperative languages is that Lean's early return applies only to the current {kw}`do`-block.
-- When the entire definition of a function is in the same {kw}`do` block, this difference doesn't matter.
-- But if {kw}`do` occurs underneath some other structures, then the difference becomes apparent.
-- For example, given the following definition of {anchorName greet}`greet`:

Lean 中的提前返回与命令式语言中的提前返回的一个重要区别是，Lean 的提前返回仅适用于当前的 {kw}`do` 块。
当函数的整个定义都在同一个 {kw}`do` 块中时，这种区别并不重要。
但是，如果 {kw}`do` 出现在其他结构之下，那么这种区别就会变得很明显。
例如，给定以下 {anchorName greet}`greet` 的定义：

```anchor greet
def greet (name : String) : String :=
  "Hello, " ++ Id.run do return name
```
-- the expression {anchorTerm greetDavid}`greet "David"` evaluates to {anchorTerm greetDavid}`"Hello, David"`, not just {anchorTerm greetDavid}`"David"`.

表达式 {anchorTerm greetDavid}`greet "David"` 的求值结果为 {anchorTerm greetDavid}`"Hello, David"`，而不仅仅是 {anchorTerm greetDavid}`"David"`。

-- # Loops
# 循环
%%%
tag := "loops"
%%%

-- Just as every program with mutable state can be rewritten to a program that passes the state as arguments, every loop can be rewritten as a recursive function.
-- From one perspective, {anchorName findHuh}`List.find?` is most clear as a recursive function.
-- After all, its definition mirrors the structure of the list: if the head passes the check, then it should be returned; otherwise look in the tail.
-- When no more entries remain, the answer is {anchorName findHuhSimple}`none`.
-- From another perspective, {anchorName findHuh}`List.find?` is most clear as a loop.
-- After all, the program consults the entries in order until a satisfactory one is found, at which point it terminates.
-- If the loop terminates without having returned, the answer is {anchorName findHuhSimple}`none`.

就像每个具有可变状态的程序都可以重写为将状态作为参数传递的程序一样，每个循环都可以重写为递归函数。
从一个角度来看，{anchorName findHuh}`List.find?` 作为递归函数最为清晰。
毕竟，它的定义反映了列表的结构：如果头部通过检查，则应将其返回；否则在尾部查找。
当没有更多条目时，答案是 {anchorName findHuhSimple}`none`。
从另一个角度来看，{anchorName findHuh}`List.find?` 作为循环最为清晰。
毕竟，程序按顺序查询条目，直到找到满意的条目，此时它终止。
如果循环终止而没有返回，则答案是 {anchorName findHuhSimple}`none`。

-- ## Looping with ForM
## 使用 ForM 循环
%%%
tag := "looping-with-forM"
%%%

-- Lean includes a type class that describes looping over a container type.
-- This class is called {anchorName ForM}`ForM`:

Lean 用一个类型类描述如何遍历容器。
这个类称为 {anchorName ForM}`ForM`：

```anchor ForM
class ForM (m : Type u → Type v) (γ : Type w₁)
    (α : outParam (Type w₂)) where
  forM (coll : γ) (f : α → m PUnit) : m PUnit
```
-- This class is quite general.
-- The parameter {anchorName ForM}`m` allows some desired effects and is typically a monad, {anchorName ForM}`γ` is the collection to be looped over, and {anchorName ForM}`α` is the type of elements from the collection.
-- Usually, {anchorName ForM}`m` is allowed to be any monad, but it is possible to have a data structure that e.g. only supports looping in {anchorName printArray}`IO`.
-- The method {anchorName ForM}`forM` takes a collection and an action to be run for its effects on each element from the collection, and is then responsible for running the actions.

这个类非常通用。
参数 {anchorName ForM}`m` 指定允许的作用，通常是一个单子。{anchorName ForM}`γ` 是要遍历的集合类型，{anchorName ForM}`α` 是元素类型。
通常可以用任何单子作为 {anchorName ForM}`m`，但也有数据结构只支持在特定单子（例如 {anchorName printArray}`IO`）中遍历。
方法 {anchorName ForM}`forM` 接受一个集合和一个要对每个元素执行的动作，负责逐一执行这些动作以产生相应的作用。

-- The instance for {anchorName ListForM}`List` allows {anchorName ListForM}`m` to be any monad, it sets {anchorName ForM}`γ` to be {anchorTerm ListForM}`List α`, and sets the class's {anchorName ForM}`α` to be the same {anchorName ListForM}`α` found in the list:

{anchorName ListForM}`List` 的实例允许 {anchorName ListForM}`m` 是任何单子，它将 {anchorName ForM}`γ` 设置为 {anchorTerm ListForM}`List α`，并将类的 {anchorName ForM}`α` 设置为列表中找到的相同 {anchorName ListForM}`α`：

```anchor ListForM
def List.forM [Monad m] : List α → (α → m PUnit) → m PUnit
  | [], _ => pure ()
  | x :: xs, action => do
    action x
    forM xs action

instance [Monad m] : ForM m (List α) α where
  forM := List.forM
```
-- The {ref "reader-io-implementation"}[function {anchorName doList (module := DirTree)}`doList` from {lit}`doug`] is {anchorName ForM}`forM` for lists.
-- {anchorName ForM}`forM` can be used to make {anchorName countLettersForM}`countLetters` much shorter:

{ref "reader-io-implementation"}[{lit}`doug` 中的函数 {anchorName doList (module := DirTree)}`doList`] 是列表的 {anchorName ForM}`forM`。
{anchorName ForM}`forM` 可用于使 {anchorName countLettersForM}`countLetters` 更短：

```anchor countLettersForM
def countLetters (str : String) : StateT LetterCounts (Except Err) Unit :=
  forM str.toList fun c => do
    if c.isAlpha then
      if vowels.contains c then
        modify fun st => {st with vowels := st.vowels + 1}
      else if consonants.contains c then
        modify fun st => {st with consonants := st.consonants + 1}
    else throw (.notALetter c)
```


-- The instance for {anchorName ManyForM}`Many` is very similar:

{anchorName ManyForM}`Many` 的实例非常相似：

```anchor ManyForM
def Many.forM [Monad m] : Many α → (α → m PUnit) → m PUnit
  | Many.none, _ => pure ()
  | Many.more first rest, action => do
    action first
    forM (rest ()) action

instance [Monad m] : ForM m (Many α) α where
  forM := Many.forM
```

-- Because {anchorName ForM}`γ` can be any type at all, {anchorName ForM}`ForM` can support non-polymorphic collections.
-- A very simple collection is one of the natural numbers less than some given number, in reverse order:

因为 {anchorName ForM}`γ` 可以是任何类型，所以 {anchorName ForM}`ForM` 可以支持非多态集合。
一个非常简单的集合是小于某个给定数字的自然数，按相反顺序排列：

```anchor AllLessThan
structure AllLessThan where
  num : Nat
```
-- Its {anchorName ForM}`ForM` operator applies the provided action to each smaller {anchorName ListCount}`Nat`:

它的 {anchorName ForM}`ForM` 运算符将提供的操作应用于每个较小的 {anchorName ListCount}`Nat`：

```anchor AllLessThanForM
def AllLessThan.forM [Monad m]
    (coll : AllLessThan) (action : Nat → m Unit) :
    m Unit :=
  let rec countdown : Nat → m Unit
    | 0 => pure ()
    | n + 1 => do
      action n
      countdown n
  countdown coll.num

instance [Monad m] : ForM m AllLessThan Nat where
  forM := AllLessThan.forM
```
-- Running {anchorName AllLessThanForMRun}`IO.println` on each number less than five can be accomplished with {anchorName ForM}`ForM`:

使用 {anchorName ForM}`ForM` 可以对小于 5 的每个数字运行 {anchorName AllLessThanForMRun}`IO.println`：
```anchor AllLessThanForMRun
#eval forM { num := 5 : AllLessThan } IO.println
```
```anchorInfo AllLessThanForMRun
4
3
2
1
0
```

-- An example {anchorName ForM}`ForM` instance that works only in a particular monad is one that loops over the lines read from an IO stream, such as standard input:

仅在特定单子中工作的 {anchorName ForM}`ForM` 实例的一个示例是循环遍历从 IO 流（例如标准输入）读取的行：

```anchor LinesOf (module := ForMIO)
structure LinesOf where
  stream : IO.FS.Stream

partial def LinesOf.forM
    (readFrom : LinesOf) (action : String → IO Unit) :
    IO Unit := do
  let line ← readFrom.stream.getLine
  if line == "" then return ()
  action line
  forM readFrom action

instance : ForM IO LinesOf String where
  forM := LinesOf.forM
```
-- The definition of {anchorName LinesOf (module := ForMIO)}`LinesOf.forM` is marked {kw}`partial` because there is no guarantee that the stream is finite.
-- In this case, {anchorName names}`IO.FS.Stream.getLine` works only in the {anchorName countToThree}`IO` monad, so no other monad can be used for looping.

由于无法保证流是有限的，{anchorName LinesOf (module := ForMIO)}`LinesOf.forM` 的定义标记为 {kw}`partial`。
这里的 {anchorName names}`IO.FS.Stream.getLine` 只能在 {anchorName countToThree}`IO` 单子中使用，因此遍历时也只能使用这个单子。

-- This example program uses this looping construct to filter out lines that don't contain letters:

此示例程序使用此循环结构过滤掉不包含字母的行：

```anchor main (module := ForMIO)
def main (argv : List String) : IO UInt32 := do
  if argv != [] then
    IO.eprintln "Unexpected arguments"
    return 1

  forM (LinesOf.mk (← IO.getStdin)) fun line => do
    if line.any (·.isAlpha) then
      IO.print line

  return 0
```
```commands formio "formio" (show := false)
$ ls
expected
test-data
$ cp ../ForMIO.lean .
$ ls
ForMIO.lean
expected
test-data
```
-- The file {lit}`test-data` contains:

文件 {lit}`test-data` 包含：

```file formio "formio/test-data"
Hello!
!!!!!
12345
abc123

Ok
```
-- Invoking this program, which is stored in {lit}`ForMIO.lean`, yields the following output:

调用此程序（存储在 {lit}`ForMIO.lean` 中）会产生以下输出：

```commands formio "formio"
$ lean --run ForMIO.lean < test-data
Hello!
abc123
Ok
```

-- ## Stopping Iteration
## 停止迭代
%%%
tag := "break"
%%%

-- Terminating a loop early is difficult to do with {anchorName ForM}`ForM`.
-- Writing a function that iterates over the {anchorName AllLessThan}`Nat`s in an {anchorName AllLessThan}`AllLessThan` only until {anchorTerm OptionTcountToThree}`3` is reached requires a means of stopping the loop partway through.
-- One way to achieve this is to use {anchorName ForM}`ForM` with the {anchorName OptionTExec}`OptionT` monad transformer.
-- The first step is to define {anchorName OptionTExec}`OptionT.exec`, which discards information about both the return value and whether or not the transformed computation succeeded:

使用 {anchorName ForM}`ForM` 很难提前终止循环。
编写一个函数，在 {anchorName AllLessThan}`AllLessThan` 中的 {anchorName AllLessThan}`Nat` 上迭代，直到达到 {anchorTerm OptionTcountToThree}`3`，这需要一种中途停止循环的方法。
实现这一点的一种方法是将 {anchorName ForM}`ForM` 与 {anchorName OptionTExec}`OptionT` 单子转换器一起使用。
第一步是定义 {anchorName OptionTExec}`OptionT.exec`，它会丢弃有关返回值以及转换后的计算是否成功的信息：

```anchor OptionTExec
def OptionT.exec [Applicative m] (action : OptionT m α) : m Unit :=
  action *> pure ()
```
-- Then, failure in the {anchorName OptionTExec}`OptionT` instance of {anchorName AlternativeOptionT (module:=Examples.MonadTransformers.Defs)}`Alternative` can be used to terminate looping early:

然后，可以使用 {anchorName AlternativeOptionT (module:=Examples.MonadTransformers.Defs)}`Alternative` 的 {anchorName OptionTExec}`OptionT` 实例中的 failure 来提前终止循环：

```anchor OptionTcountToThree
def countToThree (n : Nat) : IO Unit :=
  let nums : AllLessThan := ⟨n⟩
  OptionT.exec (forM nums fun i => do
    if i < 3 then failure else IO.println i)
```
-- A quick test demonstrates that this solution works:

一个快速测试表明该解决方案有效：

```anchor optionTCountSeven
#eval countToThree 7
```
```anchorInfo optionTCountSeven
6
5
4
3
```

-- However, this code is not so easy to read.
-- Terminating a loop early is a common task, and Lean provides more syntactic sugar to make this easier.
-- This same function can also be written as follows:

然而，这段代码并不容易阅读。
提前终止循环是一项常见任务，Lean 提供了更多的语法糖来简化此操作。
同一个函数也可以写成如下形式：

```anchor countToThree
def countToThree (n : Nat) : IO Unit := do
  let nums : AllLessThan := ⟨n⟩
  for i in nums do
    if i < 3 then break
    IO.println i
```
-- Testing it reveals that it works just like the prior version:

测试表明它的工作方式与之前的版本完全相同：

```anchor countSevenFor
#eval countToThree 7
```
```anchorInfo countSevenFor
6
5
4
3
```

:::paragraph
-- The {kw}`for`{lit}` ...`{kw}`in`{lit}` ...`{kw}`do`{lit}` ...` syntax desugars to the use of a type class called {anchorName ForInIOAllLessThan}`ForIn`, which is a somewhat more complicated version of {anchorName ForM}`ForM` that keeps track of state and early termination.
-- The standard library provides an adapter that converts a {anchorName ForM}`ForM` instance into a {anchorName ForInIOAllLessThan}`ForIn` instance, called {anchorName ForInIOAllLessThan}`ForM.forIn`.
这个适配器内部使用 {anchorName countLettersForM}`StateT` 和 {anchorName runCatch}`ExceptT`，因此 {anchorName ForM}`ForM` 实例必须适用于单子变换器构造出来的单子。仅支持某个特定单子是不够的。
-- To enable {kw}`for` loops based on a {anchorName ForM}`ForM` instance, add something like the following, with appropriate replacements for {anchorName AllLessThan}`AllLessThan` and {anchorName AllLessThan}`Nat`:
{kw}`for`{lit}` ...`{kw}`in`{lit}` ...`{kw}`do`{lit}` ...` 语法脱糖为使用名为 {anchorName ForInIOAllLessThan}`ForIn` 的类型类，它是 {anchorName ForM}`ForM` 的一个稍微复杂一点的版本，用于跟踪状态和提前终止。
标准库提供了一个适配器，可以将 {anchorName ForM}`ForM` 实例转换为 {anchorName ForInIOAllLessThan}`ForIn` 实例，称为 {anchorName ForInIOAllLessThan}`ForM.forIn`。
要启用基于 {anchorName ForM}`ForM` 实例的 {kw}`for` 循环，请添加类似以下内容，并适当替换 {anchorName AllLessThan}`AllLessThan` 和 {anchorName AllLessThan}`Nat`：

```anchor ForInIOAllLessThan
instance [Monad m] : ForIn m AllLessThan Nat where
  forIn := ForM.forIn
```
-- :::

:::

-- Early return is supported in {kw}`for` loops.
-- The translation of {kw}`do` blocks with early return into a use of an exception monad transformer applies equally well underneath {anchorName ForM}`ForM` as the earlier use of {anchorName OptionTExec}`OptionT` to halt iteration does.
-- This version of {anchorName findHuh}`List.find?` makes use of both:

{kw}`for` 循环支持提前返回。
将带有提前返回的 {kw}`do` 块转换为使用异常单子转换器，同样适用于 {anchorName ForM}`ForM` 之下，就像前面使用 {anchorName OptionTExec}`OptionT` 停止迭代一样。
此版本的 {anchorName findHuh}`List.find?` 同时使用了这两者：

```anchor findHuh
def List.find? (p : α → Bool) (xs : List α) : Option α := do
  for x in xs do
    if p x then return x
  failure
```

-- In addition to {kw}`break`, {kw}`for` loops support {kw}`continue` to skip the rest of the loop body in an iteration.
-- An alternative (but confusing) formulation of {anchorName findHuhCont}`List.find?` skips elements that don't satisfy the check:

除了 {kw}`break` 之外，{kw}`for` 循环还支持 {kw}`continue` 以跳过迭代中循环体的其余部分。
{anchorName findHuhCont}`List.find?` 的另一种（但令人困惑的）表述跳过了不满足检查的元素：

```anchor findHuhCont
def List.find? (p : α → Bool) (xs : List α) : Option α := do
  for x in xs do
    if not (p x) then continue
    return x
  failure
```

{deftech}_区间_表示某一类型中从下界到上界的一串连续元素。
端点可以是_开_的，此时区间不包含端点，也可以是_闭_的，此时区间包含端点。
区间也可以无界，这时序列可以无限延伸，或者一直延伸到该类型的最小值或最大值。

:::paragraph
Lean 用一组类型表示区间，类型名就能说明端点的性质。
这些类型名都以 {lit}`R` 开头，接下来的两个字母分别表示下界和上界：

* {lit}`o` 表示开端点，区间不包含该值。
* {lit}`c` 表示闭端点，区间包含该值。
* {lit}`i` 表示这一端无界，不限制取值。

例如，{anchorTerm names}`Std.Rco Nat` 表示左闭右开的 {anchorName names}`Nat` 序列，包含下界但不包含上界。{anchorTerm names}`Std.Roi Nat` 表示从下界的后继开始的无限 {anchorName names}`Nat` 序列。
无界的区间未必有无限多个元素。例如，{anchorTerm names}`Std.Rio Nat` 虽然没有指定下界，但 {anchorName names}`Nat` 本身的最小值是 {anchorTerm names}`0`，所以这个序列是有限的。
:::

Lean 提供了构造区间的专用语法，可以分别指定两端的边界。
在两个端点之间写三个点就能表示区间。端点可以是具体的值，也可以用星号表示无界。
例如，从 {anchorTerm ranges}`3` 到 {anchorTerm ranges}`10` 的区间写作 {anchorTerm ranges}`3...10`，类型为 {anchorTerm ranges}`Std.Rco Nat`。
区间默认左闭右开。
也就是说，{anchorTerm ranges}`3...10` 包含 {anchorTerm ranges}`3`，但不包含 {anchorTerm ranges}`10`。
可以用 {lit}`<` 显式指定下界或上界为开端点，用 {lit}`=` 指定上界为闭端点。
{anchorTerm ranges}`3<...=10` 不包含 {anchorTerm ranges}`3`，但包含 {anchorTerm ranges}`10`。{anchorTerm ranges}`3...=10` 包含两个端点，而 {anchorTerm ranges}`3<...10` 两个端点都不包含。
{anchorTerm ranges}`3<...=10` 的类型是 {anchorTerm ranges}`Std.Roc Nat`，{anchorTerm ranges}`3<...10` 的类型是 {anchorTerm ranges}`Std.Roo Nat`。
区间 {anchorTerm ranges}`*...5` 包含 {anchorTerm ranges}`0`、{anchorTerm ranges}`1`、{anchorTerm ranges}`2`、{anchorTerm ranges}`3` 和 {anchorTerm ranges}`4`，而 {anchorTerm ranges}`3...*` 包含所有大于等于 {anchorTerm ranges}`3` 的自然数。

区间中的元素始终按升序排列。
如果下界大于上界，区间就是空的，不会反向枚举。
例如，{anchorTerm ranges}`10...3` 是空区间。

:::paragraph
只要有相应的类型类实例，就可以在 {kw}`for` 循环中依次取出区间内的值。
下面的程序打印从四到八的偶数：
```anchor fourToEight
def fourToEight : IO Unit := do
  for i in 2...5 do
    IO.println (i * 2)
```
运行结果如下：
```anchorInfo fourToEightOut
4
6
8
```
下面的代码显示从 {anchorTerm showLetters}`'l'` 到 {anchorTerm showLetters}`'p'` 的字母：
```anchor showLetters
#eval do
  for letter in 'l'...='p' do
    IO.println letter
```
```anchorInfo showLetters
l
m
n
o
p
```
:::


最后，{kw}`for` 循环还支持同时遍历多个集合，只需用逗号分隔各个 {kw}`in` 子句。
任一集合的元素用完时循环就会停止，因此下面的声明

```anchor parallelLoop
def parallelLoop := do
  for x in ["currant", "gooseberry", "rowan"], y in 'a'...'e' do
    IO.println (x, y)
```
会产生三行输出：
```anchor parallelLoopOut
#eval parallelLoop
```
```anchorInfo parallelLoopOut
(currant, a)
(gooseberry, b)
(rowan, c)
```

-- Many data structures implement an enhanced version of the {anchorName ForInIOAllLessThan}`ForIn` type class that adds evidence that the element was drawn from the collection to the loop body.
-- These can be used by providing a name for the evidence prior to the name of the element.
-- This function prints all the elements of an array together with their indices, and the compiler is able to determine that the array lookups are all safe due to the evidence {anchorName printArray}`h`:

许多数据结构实现了 {anchorName ForInIOAllLessThan}`ForIn` 类型类的增强版本，该版本向循环体添加了元素是从集合中提取的证据。
可以通过在元素名称之前提供证据名称来使用这些证据。
此函数打印数组的所有元素及其索引，并且编译器能够确定数组查找都是安全的，因为有证据 {anchorName printArray}`h`：

```anchor printArray
def printArray [ToString α] (xs : Array α) : IO Unit := do
  for h : i in 0...xs.size do
    IO.println s!"{i}:\t{xs[i]}"
```
-- In this example, {anchorName printArray}`h` is evidence that {anchorTerm printArrayEv}`i ∈ 0...xs.size`, and the tactic that checks whether {anchorTerm printArrayEv}`xs[i]` is safe is able to transform this into evidence that {anchorTerm printArrayEv}`i < xs.size`.

这里，{anchorName printArray}`h` 是 {anchorTerm printArrayEv}`i ∈ 0...xs.size` 的证据。检查 {anchorTerm printArrayEv}`xs[i]` 是否安全的策略能将其转换成 {anchorTerm printArrayEv}`i < xs.size` 的证据。

-- # Mutable Variables
# 可变变量
%%%
tag := "let-mut"
%%%

-- In addition to early {kw}`return`, {kw}`else`-less {kw}`if`, and {kw}`for` loops, Lean supports local mutable variables within a {kw}`do` block.
-- Behind the scenes, these mutable variables desugar to code that's equivalent to {anchorName twoStateT}`StateT`, rather than being implemented by true mutable variables.
-- Once again, functional programming is used to simulate imperative programming.

除了提前 {kw}`return`、无 {kw}`else` 的 {kw}`if` 和 {kw}`for` 循环之外，Lean 还支持 {kw}`do` 块内的局部可变变量。
在幕后，这些可变变量脱糖为等效于 {anchorName twoStateT}`StateT` 的代码，而不是由真正的可变变量实现。
再一次，函数式编程被用来模拟命令式编程。

-- A local mutable variable is introduced with {kw}`let mut` instead of plain {kw}`let`.
-- The definition {anchorName two}`two`, which uses the identity monad {anchorName sameBlock}`Id` to enable {kw}`do`-syntax without introducing any effects, counts to {anchorTerm two_spec}`2`:

局部可变变量是用 {kw}`let mut` 而不是普通的 {kw}`let` 引入的。
定义 {anchorName two}`two` 借助恒等单子 {anchorName sameBlock}`Id` 使用 {kw}`do` 语法，不引入任何作用。它会数到 {anchorTerm two_spec}`2`：

```anchor two
def two : Nat := Id.run do
  let mut x := 0
  x := x + 1
  x := x + 1
  return x
```
-- This code is equivalent to a definition that uses {anchorName twoStateT}`StateT` to add {anchorTerm twoStateT}`1` twice:

此代码等效于使用 {anchorName twoStateT}`StateT` 将 {anchorTerm twoStateT}`1` 加两次的定义：

```anchor twoStateT
def two : Nat :=
  let block : StateT Nat Id Nat := do
    modify (· + 1)
    modify (· + 1)
    return (← get)
  let (result, _finalState) := block 0
  result
```

-- Local mutable variables work well with all the other features of {kw}`do`-notation that provide convenient syntax for monad transformers.
-- The definition {anchorName three}`three` counts the number of entries in a three-entry list:

局部可变变量与 {kw}`do`-标记的所有其他特性配合良好，这些特性为单子转换器提供了方便的语法。
定义 {anchorName three}`three` 计算三条目列表中的条目数：

```anchor three
def three : Nat := Id.run do
  let mut x := 0
  for _ in [1, 2, 3] do
    x := x + 1
  return x
```
-- Similarly, {anchorName six}`six` adds the entries in a list:

同样，{anchorName six}`six` 将列表中的条目相加：

```anchor six
def six : Nat := Id.run do
  let mut x := 0
  for y in [1, 2, 3] do
    x := x + y
  return x
```

-- {anchorName ListCount}`List.count` counts the number of entries in a list that satisfy some check:

{anchorName ListCount}`List.count` 计算列表中满足某些检查的条目数：

```anchor ListCount
def List.count (p : α → Bool) (xs : List α) : Nat := Id.run do
  let mut found := 0
  for x in xs do
    if p x then found := found + 1
  return found
```

-- Local mutable variables can be more convenient to use and easier to read than an explicit local use of {anchorName twoStateT}`StateT`.
-- However, they don't have the full power of unrestricted mutable variables from imperative languages.
-- In particular, they can only be modified in the {kw}`do`-block in which they are introduced.
-- This means, for instance, that {kw}`for`-loops can't be replaced by otherwise-equivalent recursive helper functions.
-- This version of {anchorName nonLocalMut}`List.count`:

局部可变变量比显式局部使用 {anchorName twoStateT}`StateT` 使用起来更方便，也更容易阅读。
但是，它们没有命令式语言中不受限制的可变变量的全部功能。
特别是，它们只能在引入它们的 {kw}`do` 块中进行修改。
这意味着，例如，{kw}`for` 循环不能被其他等效的递归辅助函数替换。
此版本的 {anchorName nonLocalMut}`List.count`：

```anchor nonLocalMut
def List.count (p : α → Bool) (xs : List α) : Nat := Id.run do
  let mut found := 0
  let rec go : List α → Id Unit
    | [] => pure ()
    | y :: ys => do
      if p y then found := found + 1
      go ys
  return found
```
-- yields the following error on the attempted mutation of {anchorName nonLocalMut}`found`:

在尝试修改 {anchorName nonLocalMut}`found` 时产生以下错误：

```anchorError nonLocalMut
Variable `found` cannot be mutated. Only variables declared using `let mut` can be mutated.
      If you did not intend to mutate but define `found`, consider using `let found` instead
```
-- This is because the recursive function is written in the identity monad, and only the monad of the {kw}`do`-block in which the variable is introduced is transformed with {anchorName twoStateT}`StateT`.

这是因为递归函数是用恒等单子编写的，只有引入变量的 {kw}`do` 块的单子才会用 {anchorName twoStateT}`StateT` 进行转换。

-- # What counts as a {kw}`do` block?
# 什么是 {kw}`do` 块？
%%%
tag := "do-block-boundaries"
%%%

-- Many features of {kw}`do`-notation apply only to a single {kw}`do`-block.
-- Early return terminates the current block, and mutable variables can only be mutated in the block that they are defined in.
-- To use them effectively, it's important to know what counts as “the same block”.

{kw}`do`-标记的许多特性仅适用于单个 {kw}`do` 块。
提前返回终止当前块，可变变量只能在定义它们的块中进行修改。
为了有效地使用它们，了解什么算作“同一个块”非常重要。

-- Generally speaking, the indented block following the {kw}`do` keyword counts as a block, and the immediate sequence of statements underneath it are part of that block.
-- Statements in independent blocks that are nonetheless contained in a block are not considered part of the block.
-- However, the rules that govern what exactly counts as the same block are slightly subtle, so some examples are in order.
-- The precise nature of the rules can be tested by setting up a program with a mutable variable and seeing where the mutation is allowed.
-- This program has a mutation that is clearly in the same block as the mutable variable:

一般来说，{kw}`do` 关键字后面的缩进块算作一个块，其下方的直接语句序列是该块的一部分。
独立块中的语句虽然包含在一个块中，但不被视为该块的一部分。
但是，控制什么算作同一个块的规则稍微有些微妙，因此需要举一些例子。
可以通过设置一个带有可变变量的程序并查看允许修改的位置来测试规则的确切性质。
此程序的修改显然与可变变量在同一个块中：

```anchor sameBlock
example : Id Unit := do
  let mut x := 0
  x := x + 1
```

-- When a mutation occurs in a {kw}`do`-block that is part of a {kw}`let`-statement that defines a name using {lit}`:=`, then it is not considered to be part of the block:

当修改发生在作为使用 {lit}`:=` 定义名称的 {kw}`let` 语句的一部分的 {kw}`do` 块中时，它不被视为该块的一部分：

```anchor letBodyNotBlock
example : Id Unit := do
  let mut x := 0
  let other := do
    x := x + 1
  other
```
```anchorError letBodyNotBlock
Variable `x` cannot be mutated. Only variables declared using `let mut` can be mutated.
      If you did not intend to mutate but define `x`, consider using `let x` instead
```
-- However, a {kw}`do`-block that occurs under a {kw}`let`-statement that defines a name using {lit}`←` is considered part of the surrounding block.
-- The following program is accepted:

但是，出现在使用 {lit}`←` 定义名称的 {kw}`let` 语句下的 {kw}`do` 块被视为周围块的一部分。
以下程序被接受：

```anchor letBodyArrBlock
example : Id Unit := do
  let mut x := 0
  let other ← do
    x := x + 1
  pure other
```

-- Similarly, {kw}`do`-blocks that occur as arguments to functions are independent of their surrounding blocks.

同样，作为函数参数出现的 {kw}`do` 块独立于其周围的块。
-- The following program is not accepted:

以下程序不被接受：

```anchor funArgNotBlock
example : Id Unit := do
  let mut x := 0
  let addFour (y : Id Nat) := Id.run y + 4
  addFour do
    x := 5
```
```anchorError funArgNotBlock
Variable `x` cannot be mutated. Only variables declared using `let mut` can be mutated.
      If you did not intend to mutate but define `x`, consider using `let x` instead
```

-- If the {kw}`do` keyword is completely redundant, then it does not introduce a new block.
-- This program is accepted, and is equivalent to the first one in this section:

如果 {kw}`do` 关键字完全是多余的，那么它不会引入新的块。
此程序被接受，并且等效于本节中的第一个程序：

```anchor collapsedBlock
example : Id Unit := do
  let mut x := 0
  do x := x + 1
```

-- The contents of branches under a {kw}`do` (such as those introduced by {kw}`match` or {kw}`if`) are considered to be part of the surrounding block, whether or not a redundant {kw}`do` is added.
-- The following programs are all accepted:

{kw}`do` 下的分支内容（例如由 {kw}`match` 或 {kw}`if` 引入的内容）被视为周围块的一部分，无论是否添加了多余的 {kw}`do`。
以下程序都被接受：

```anchor ifDoSame
example : Id Unit := do
  let mut x := 0
  if x > 2 then
    x := x + 1
```

```anchor ifDoDoSame
example : Id Unit := do
  let mut x := 0
  if x > 2 then do
    x := x + 1
```

```anchor matchDoSame
example : Id Unit := do
  let mut x := 0
  match true with
  | true => x := x + 1
  | false => x := 17
```

```anchor matchDoDoSame
example : Id Unit := do
  let mut x := 0
  match true with
  | true => do
    x := x + 1
  | false => do
    x := 17
```
-- Similarly, the {kw}`do` that occurs as part of the {kw}`for` and {kw}`unless` syntax is just part of their syntax, and does not introduce a fresh {kw}`do`-block.
-- These programs are also accepted:

同样，作为 {kw}`for` 和 {kw}`unless` 语法的一部分出现的 {kw}`do` 只是其语法的一部分，不会引入新的 {kw}`do` 块。
这些程序也被接受：

```anchor doForSame
example : Id Unit := do
  let mut x := 0
  for y in 1...5 do
   x := x + y
```

```anchor doUnlessSame
example : Id Unit := do
  let mut x := 0
  unless 1 < 5 do
    x := x + 1
```


-- # Imperative or Functional Programming?
# 命令式还是函数式编程？
%%%
tag := "imperative-or-functional"
%%%

-- The imperative features provided by Lean's {kw}`do`-notation allow many programs to very closely resemble their counterparts in languages like Rust, Java, or C#.
-- This resemblance is very convenient when translating an imperative algorithm into Lean, and some tasks are just most naturally thought of imperatively.
-- The introduction of monads and monad transformers enables imperative programs to be written in purely functional languages, and {kw}`do`-notation as a specialized syntax for monads (potentially locally transformed) allows functional programmers to have the best of both worlds: the strong reasoning principles afforded by immutability and a tight control over available effects through the type system are combined with syntax and libraries that allow programs that use effects to look familiar and be easy to read.
-- Monads and monad transformers allow functional versus imperative programming to be a matter of perspective.

Lean 的 {kw}`do`-标记提供的命令式特性使得许多程序非常类似于 Rust、Java 或 C# 等语言中的对应程序。
这种相似性在将命令式算法转换为 Lean 时非常方便，而且有些任务最自然地被认为是命令式的。
单子和单子转换器的引入使得命令式程序可以用纯函数式语言编写，而 {kw}`do`-标记作为单子（可能经过局部转换）的专用语法，允许函数式程序员两全其美：不可变性提供的强大推理原则和通过类型系统对可用效果的严格控制，与允许使用效果的程序看起来熟悉且易于阅读的语法和库相结合。
单子和单子转换器使得函数式编程与命令式编程成为一个视角问题。


-- # Exercises
# 练习
%%%
tag := "monad-transformer-do-exercises"
%%%

--  * Rewrite {lit}`doug` to use {kw}`for` instead of the {anchorName doList (module:=DirTree)}`doList` function.
--  * Are there other opportunities to use the features introduced in this section to improve the code? If so, use them!

 * 重写 {lit}`doug` 以使用 {kw}`for` 而不是 {anchorName doList (module:=DirTree)}`doList` 函数。
 * 是否还有其他机会使用本节介绍的特性来改进代码？如果有，请使用它们！
