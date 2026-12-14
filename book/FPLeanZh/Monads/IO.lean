module
public import VersoManual
import FPLeanZh.Examples

open Verso.Genre Manual
open Verso Code External

open FPLeanZh

set_option verso.exampleProject "../examples"
set_option verso.exampleModule "Examples.Monads.IO"

-- The IO Monad
#doc (Manual) "IO 单子" =>
%%%
file := "IO"
tag := "io-monad"
%%%


-- {anchorName names}`IO` as a monad can be understood from two perspectives, which were described in the section on {ref "running-a-program"}[running programs].
-- Each can help to understand the meanings of {anchorName names}`pure` and {anchorName names}`bind` for {anchorName names}`IO`.

{anchorName names}`IO` 作为单子可以从两个角度理解，这在 {ref "running-a-program"}[运行程序] 一节中进行了描述。
每个角度都可以帮助理解 {anchorName names}`IO` 的 {anchorName names}`pure` 和 {anchorName names}`bind` 的含义。

-- From the first perspective, an {anchorName names}`IO` action is an instruction to Lean's run-time system.
-- For example, the instruction might be “read a string from this file descriptor, then re-invoke the pure Lean code with the string”.
-- This perspective is an _exterior_ one, viewing the program from the perspective of the operating system.
-- In this case, {anchorName names}`pure` is an {anchorName names}`IO` action that does not request any effects from the RTS, and {anchorName names}`bind` instructs the RTS to first carry out one potentially-effectful operation and then invoke the rest of the program with the resulting value.

从第一个视角看，{anchorName names}`IO` 活动是 Lean 运行时系统的指令。
例如，指令可能是 “从该文件描述符读取字符串，然后使用该字符串重新调用纯 Lean 代码”。
这是一种 *外部* 的视角，即从操作系统的视角看待程序。
在这种情况下，{anchorName names}`pure` 是一个不请求 RTS 产生任何作用的 {anchorName names}`IO` 活动，
而 {anchorName names}`bind` 指示 RTS 首先执行一个产生潜在作用的操作，然后使用结果值调用程序的其余部分。

-- From the second perspective, an {anchorName names}`IO` action transforms the whole world.
-- {anchorName names}`IO` actions are actually pure, because they receive a unique world as an argument and then return the changed world.
-- This perspective is an _interior_ one that matches how {anchorName names}`IO` is represented inside of Lean.
-- The world is represented in Lean as a token, and the {anchorName names}`IO` monad is structured to make sure that each token is used exactly once.

从第二个视角看，{anchorName names}`IO` 活动会变换整个世界。{anchorName names}`IO` 活动实际上是纯（Pure）的，
因为它接受一个唯一的世界作为参数，然后返回改变后的世界。
这是一种 *内部* 的视角，它对应了 {anchorName names}`IO` 在 Lean 中的表示方式。
世界在 Lean 中表示为一个标记，而 {anchorName names}`IO` 单子的结构化可以确保标记刚好使用一次。

-- To see how this works, it can be helpful to peel back one definition at a time.
-- The {kw}`#print` command reveals the internals of Lean datatypes and definitions.
-- For example,

为了了解其工作原理，逐层解析它的定义会很有帮助。
{kw}`#print` 命令揭示了 Lean 数据类型和定义的内部结构。例如：

```anchor printNat
#print Nat
```
-- results in

的结果为

```anchorInfo printNat
inductive Nat : Type
number of parameters: 0
constructors:
Nat.zero : Nat
Nat.succ : Nat → Nat
```
-- and

而

```anchor printStringToLower
#print String.toLower
```
-- results in

的结果为

```anchorInfo printStringToLower
def String.toLower : String → String :=
fun s => String.map Char.toLower s
```

-- Sometimes, the output of {kw}`#print` includes Lean features that have not yet been presented in this book.
-- For example,

有时，{kw}`#print` 的输出包含了本书中尚未展示的 Lean 特性。例如：

```anchor printListHeadHuh
#print List.head?
```
-- produces

会产生

```anchorInfo printListHeadHuh
def List.head?.{u} : {α : Type u} → List α → Option α :=
fun {α} x =>
  match x with
  | [] => none
  | a :: tail => some a
```
-- which includes a {lit}`.{u}` after the definition's name, and annotates types as {anchorTerm names}`Type u` rather than just {anchorTerm names}`Type`.
-- This can be safely ignored for now.

它在定义名的后面包含了一个 {lit}`.{u}`，并将类型标注为 {anchorTerm names}`Type u` 而非只是 {anchorTerm names}`Type`。
目前可以安全地忽略它。

-- Printing the definition of {anchorName names}`IO` shows that it's defined in terms of simpler structures:

打印 {anchorName names}`IO` 的定义表明它是根据更简单的结构定义的：

```anchor printIO
#print IO
```
```anchorInfo printIO
@[reducible] def IO : Type → Type :=
EIO IO.Error
```
-- {anchorName printIOError}`IO.Error` represents all the errors that could be thrown by an {anchorName names}`IO` action:

{anchorName printIOError}`IO.Error` 表示 {anchorName names}`IO` 活动可能抛出的所有错误：

```anchor printIOError
#print IO.Error
```
```anchorInfo printIOError
inductive IO.Error : Type
number of parameters: 0
constructors:
IO.Error.alreadyExists : Option String → UInt32 → String → IO.Error
IO.Error.otherError : UInt32 → String → IO.Error
IO.Error.resourceBusy : UInt32 → String → IO.Error
IO.Error.resourceVanished : UInt32 → String → IO.Error
IO.Error.unsupportedOperation : UInt32 → String → IO.Error
IO.Error.hardwareFault : UInt32 → String → IO.Error
IO.Error.unsatisfiedConstraints : UInt32 → String → IO.Error
IO.Error.illegalOperation : UInt32 → String → IO.Error
IO.Error.protocolError : UInt32 → String → IO.Error
IO.Error.timeExpired : UInt32 → String → IO.Error
IO.Error.interrupted : String → UInt32 → String → IO.Error
IO.Error.noFileOrDirectory : String → UInt32 → String → IO.Error
IO.Error.invalidArgument : Option String → UInt32 → String → IO.Error
IO.Error.permissionDenied : Option String → UInt32 → String → IO.Error
IO.Error.resourceExhausted : Option String → UInt32 → String → IO.Error
IO.Error.inappropriateType : Option String → UInt32 → String → IO.Error
IO.Error.noSuchThing : Option String → UInt32 → String → IO.Error
IO.Error.unexpectedEof : IO.Error
IO.Error.userError : String → IO.Error
```
-- {anchorTerm names}`EIO ε α` represents {anchorName names}`IO` actions that will either terminate with an error of type {anchorName names}`ε` or succeed with a value of type {anchorName names}`α`.
-- This means that, like the {anchorTerm names}`Except ε` monad, the {anchorName names}`IO` monad includes the ability to define error handling and exceptions.

{anchorTerm names}`EIO ε α` 表示一个 {anchorName names}`IO` 活动，它将以类型为 {anchorTerm names}`ε` 的错误表示终止，或者以类型为 {anchorTerm names}`α` 的值表示成功。
这意味着，与 {anchorTerm names}`Except ε` 单子一样，{anchorName names}`IO` 单子也包括定义错误处理和异常的能力。

-- Peeling back another layer, {anchorName names}`EIO` is itself defined in terms of a simpler structure:

剥离另一层，{anchorName names}`EIO` 本身又是根据更简单的结构定义的：

```anchor printEIO
#print EIO
```
```anchorInfo printEIO
def EIO : Type → Type → Type :=
fun ε α => EST ε IO.RealWorld α
```
-- The {anchorName printEStateM}`EST` monad includes both errors and state—it's similar to a combination of {anchorName names}`Except` and {anchorName State (module := Examples.Monads)}`State`.
-- It is defined using another type, {anchorName printEStateMResult}`EST.Out`:

{anchorName printEStateM}`EST` 单子既能处理错误，又能传递状态，类似于 {anchorName names}`Except` 和 {anchorName State (module := Examples.Monads)}`State` 的组合。
它的定义用到了另一个类型 {anchorName printEStateMResult}`EST.Out`：

```anchor printEStateM
#print EST
```
```anchorInfo printEStateM
def EST : Type → Type → Type → Type :=
fun ε σ α => Void σ → EST.Out ε σ α
```
-- In other words, a program with type {anchorTerm EStateMNames}`EST ε σ α` is a function that accepts an initial state of type {anchorName EStateMNames}`σ` and returns an {anchorTerm EStateMNames}`EST.Out ε σ α`.
-- The state is wrapped in the type {anchorName VoidSigma}`Void`, which is an internal primitive that causes a value to be erased from compiled code; {anchorTerm VoidSigma}`Void σ` has the same representation as {anchorName save (module:=Examples.Monads)}`Unit`.

换句话说，类型为 {anchorTerm EStateMNames}`EST ε σ α` 的程序是一个函数，它接受类型为 {anchorName EStateMNames}`σ` 的初始状态，返回一个 {anchorTerm EStateMNames}`EST.Out ε σ α`。
状态包裹在 {anchorName VoidSigma}`Void` 中。这个内部原语让编译器擦除其中的值，所以 {anchorTerm VoidSigma}`Void σ` 与 {anchorName save (module:=Examples.Monads)}`Unit` 的运行时表示相同。


-- {anchorName EStateMNames}`EST.Out` is very much like the definition of {anchorName names}`Except`, with one constructor that indicates a successful termination and one constructor that indicates an error:

{anchorName EStateMNames}`EST.Out` 的定义和 {anchorName names}`Except` 很相似，一个构造子表示正常结束，另一个表示出错：


```anchor printEStateMResult
#print EST.Out
```
```anchorInfo printEStateMResult
inductive EST.Out : Type → Type → Type → Type
number of parameters: 3
constructors:
EST.Out.ok : {ε σ α : Type} → α → Void σ → EST.Out ε σ α
EST.Out.error : {ε σ α : Type} → ε → Void σ → EST.Out ε σ α
```
-- Just like {anchorTerm Except (module:=Examples.Monads)}`Except ε α`, the {anchorName names (show := ok)}`EST.Out.ok` constructor includes a result of type {anchorName Except (module:=Examples.Monads)}`α`, and the {anchorName names (show := error)}`EST.Out.error` constructor includes an exception of type {anchorName Except (module:=Examples.Monads)}`ε`.
-- Unlike {anchorName names}`Except`, both constructors have an additional state field that includes the final state of the computation.

与 {anchorTerm Except (module:=Examples.Monads)}`Except ε α` 类似，构造子 {anchorName names (show := ok)}`EST.Out.ok` 包含一个类型为 {anchorName Except (module:=Examples.Monads)}`α` 的结果，而构造子 {anchorName names (show := error)}`EST.Out.error` 包含一个类型为 {anchorName Except (module:=Examples.Monads)}`ε` 的异常。
与 {anchorName names}`Except` 不同，
这两个构造子都有一个附加的状态字段，其中包含计算的最终状态。

-- The {anchorName names}`Monad` instance for {anchorTerm names}`EST ε σ` requires {anchorName names}`pure` and {anchorName names}`bind`.
-- Just as with {anchorName State (module:=Examples.Monads)}`State`, the implementation of {anchorName names}`pure` for {anchorName names}`EST` accepts an initial state and returns it unchanged, and just as with {anchorName names}`Except`, it returns its argument in the {anchorName names (show := ok)}`EST.Out.ok` constructor:

为 {anchorTerm names}`EST ε σ` 定义 {anchorName names}`Monad` 实例需要实现 {anchorName names}`pure` 和 {anchorName names}`bind`。
与 {anchorName State (module:=Examples.Monads)}`State` 一样，{anchorName names}`EST` 的 {anchorName names}`pure` 实现接受初始状态并原样返回。与 {anchorName names}`Except` 一样，它把传入的参数包裹在构造子 {anchorName names (show := ok)}`EST.Out.ok` 中：


```anchor printEStateMpure
#print EST.pure
```
```anchorInfo printEStateMpure
protected def EST.pure : {α ε σ : Type} → α → EST ε σ α :=
fun {α ε σ} a s => EST.Out.ok a s
```
-- {kw}`protected` means that the full name {anchorName printEStateMpure}`EST.pure` is needed even if the {anchorName names}`EST` namespace has been opened.

{kw}`protected` 表示即使打开了 {anchorName names}`EST` 命名空间，也必须写出完整名称 {anchorName printEStateMpure}`EST.pure`。

同样，{anchorName names}`EST` 的 {anchorName names}`bind` 也以初始状态为参数。
-- It passes this initial state to its first action.
-- Like {anchorName names}`bind` for {anchorName names}`Except`, it then checks whether the result is an error.
-- If so, the error is returned unchanged and the second argument to {anchorName names}`bind` remains unused.
-- If the result was a success, then the second argument is applied to both the returned value and to the resulting state.

它将初始状态传递给第一个动作。
与 {anchorName names}`Except` 的 {anchorName names}`bind` 一样，它然后检查结果是否为错误。如果是，则错误将保持不变，
并且 {anchorName names}`bind` 的第二个参数保持未使用。如果结果成功，则将第二个参数应用于返回值和结果状态。

```anchor printEStateMbind
#print EST.bind
```
```anchorInfo printEStateMbind
protected def EST.bind : {ε σ α β : Type} → EST ε σ α → (α → EST ε σ β) → EST ε σ β :=
fun {ε σ α β} x f s =>
  match x s with
  | EST.Out.ok a s => f a s
  | EST.Out.error e s => EST.Out.error e s
```

-- Putting all of this together, {anchorName names}`IO` is a monad that tracks state and errors at the same time.
-- The collection of available errors is that given by the datatype {anchorName printIOError}`IO.Error`, which has constructors that describe many things that can go wrong in a program.

-- Each basic {anchorName names}`IO` action receives this real world and returns another one, paired either with an error or a result.
-- In {anchorName names}`IO`, {anchorName names}`pure` returns the world unchanged, while {anchorName names}`bind` passes the modified world from one action into the next action.

综上所述，{anchorName names}`IO` 是同时跟踪状态和错误的单子。可用错误的集合由数据类型 {anchorName printIOError}`IO.Error` 给出，
该数据类型具有描述程序中可能出错的许多情况的构造子。状态是一种表示现实世界的类型，
称为 {anchorTerm RealWorld}`IO.RealWorld`。每个基本的 {anchorName names}`IO` 活动都会接收这个现实世界并返回另一个，与错误或结果配对。
在 {anchorName names}`IO` 中，{anchorName names}`pure` 返回未更改的世界，而 {anchorName names}`bind` 将修改后的世界从一个活动传递到下一个活动。

-- Because the entire universe doesn't fit in a computer's memory, the world being passed around is just a representation.
-- So long as world tokens are not re-used, the representation is safe.
-- This means that world tokens do not need to contain any data at all:

由于计算机内存无法容纳整个宇宙，因此传递的世界仅仅是一种表示。
只要不重复使用世界标记，该表示就是安全的。

{anchorTerm RealWorld}`IO.RealWorld` 是一个平凡的原始类型。它只在 {anchorName VoidSigma}`Void` 内部使用，因此无需任何运行时表示。
