module
public import VersoManual
import FPLeanZh.Examples

open Verso.Genre Manual
open Verso.Code.External

open FPLeanZh

set_option verso.exampleProject "../examples"
set_option verso.exampleModule "Examples.SpecialTypes"

#doc (Manual) "特殊类型" =>
%%%
tag := "runtime-special-types"
file := "SpecialTypes"
%%%

理解数据在内存中的表示非常重要。通常，可以从数据类型的定义中理解它的表示。
每个构造子对应于内存中的一个对象，该对象有一个包含标记和引用计数的头。
构造子的参数分别由指向其他对象的指针表示。换句话说，{anchorName all}`List` 实际上是一个链表，
从 {kw}`structure` 中提取一个字段实际上只是跟随一个指针。

然而，这个规则有一些重要的例外。编译器对许多类型进行了特殊处理。
例如，类型 {anchorName all}`UInt32` 被定义为 {anchorTerm all}`Fin (2 ^ 32)`，但在运行时它会被替换为基于机器字的实际原生实现。
类似地，尽管 {anchorName all}`Nat` 的定义暗示了一个类似于 {anchorTerm all}`List Unit` 的实现，
但实际的运行时表示会对足够小的数字使用立即（immediate）机器字，
对较大的数字则使用高效的任意精度算术库。Lean 编译器会将使用模式匹配的定义转换为与其表示对应的适当操作，
并且对加法和减法等操作的调用会被映射到底层算术库中的快速操作。
毕竟，加法不应该花费与加数大小成线性的时间。

由于某些类型具有特殊表示，因此在使用它们时需要小心。
这些类型中的大多数由编译器特殊处理的 {kw}`structure` 组成。对于这些结构体，
对这类结构体直接使用构造子或字段访问器，可能会在高效的运行时表示和方便证明的表示之间触发开销很大的转换。

例如，数组被定义为一个包裹链表的结构体。
编译后，数组采用高效的动态数组表示。把构造子 {moduleName}`Array.mk` 应用于链表，会在线性时间内将它转换为动态数组。
字段访问器 {anchorName sequences}`toList` 把数组转换回链表，同样需要线性时间。
这样定义 {anchorName sequences}`Array` 完全是为了方便证明数组的性质。在实际执行的代码里，应尽量避免这些转换。
同样，{anchorName all}`String` 的定义是一个结构体，包含字节数组和证明这些字节是合法 UTF-8 编码的证据。运行时表示还有一个字段用于缓存字符数。
只有合法的字节数组才能传给构造子，因此无需再次验证 UTF-8 编码，但计算字符数仍需线性时间。
访问器 {anchorName StringDetail}`toByteArray` 会分配新的字节数组并复制底层字节，时间和空间开销都是线性的。
编译器会将许多基本字符串操作替换为高效的实现，在条件允许时就地修改字符串，省去分配新字符串的开销。

类型本身和命题的证明都会从编译后的代码中完全擦除。换句话说，它们不会占用任何空间，
证明过程中可能执行的任何计算也同样会被擦除，
这样一来，证明时可以把数组当作归纳定义的链表，甚至可以用归纳法证明其性质，程序运行时也无需付出转换的代价。
而不会在程序运行时施加缓慢的转换步骤。对于这些内置类型，数据的简便逻辑表示并不意味着程序一定会很慢。

如果一个结构体类型只有一个非类型，非证明的字段，那么构造子自身会在运行时消失，
并被替换为其单个参数。换句话说，其子类型与其底层类型完全相同，不会带有额外的间接层。
同样，{anchorName all}`Fin` 在内存中只是 {anchorName all}`Nat`，并且可以创建单字段结构体来跟踪 {anchorName all}`Nat` 或 {anchorName all}`String` 的不同用法，
而无需支付性能损失。如果一个构造子没有非类型，非证明的参数，那么该构造子也会消失，
并被一个常量值替换，否则指针将用于该常量值。这意味着 {anchorName all}`true`、{anchorName all}`false` 和 {anchorName all}`none` 是常量值，
而非指向堆分配对象的指针。

以下类型拥有特殊的表示：

:::table +header
*
  * 类型
  * 逻辑表示
  * 运行时表示

*
  * {anchorName all}`Nat`
  * 一元（Unary），每个 {anchorTerm all}`Nat.succ` 都有一个指针
  * 高效的任意精度整数

*
  * {anchorName all}`Int`
  * 一个和类型（Sum Type），具有正值或负值的构造子，每个都包含一个 {anchorName all}`Nat`
  * 高效的任意精度整数

*
  * {anchorTerm all}`BitVec w`
  * 一个具有适当界限 $`2^w` 的 {anchorName all}`Fin`
  * 高效的任意精度整数

*
  * {anchorName all}`UInt8`, {anchorName all}`UInt16`, {anchorName all}`UInt32`, {anchorName all}`UInt64`, {anchorName all}`USize`
  * 正确宽度的位向量
  * 固定精度机器整数

*
  * {anchorName all}`Int8`, {anchorName all}`Int16`, {anchorName all}`Int32`, {anchorName all}`Int64`, {anchorName all}`ISize`
  * 相同宽度的包装无符号整数
  * 固定精度机器整数

*
  * {anchorName all}`Char`
  * 一个 {anchorName all}`UInt32` 配对一个它是有效代码点的证明
  * 普通字符

*
  * {anchorName all}`String`
  * 结构体，包含名为 {anchorTerm StringDetail}`toByteArray` 的 {anchorTerm StringDetail}`ByteArray` 字段和数组是合法 UTF-8 编码的证明
  * UTF-8 编码的字符串和字符数

*
  * {anchorTerm sequences}`Array α`
  * 一个结构体，包含一个 {anchorTerm sequences}`List α` 在名为 {anchorName sequences}`toList` 的字段中
  * 指向 {anchorName sequences}`α` 值的指针的打包数组

*
  * {anchorTerm all}`Sort u`
  * 一个类型
  * 完全擦除

*
  * 命题的证明
  * 当被视为证据类型时，命题所暗示的任何数据
  * 完全擦除
:::

# 练习
%%%
tag := "runtime-special-types-exercise"
%%%

{ref "positive-numbers"}[{anchorName Pos (module := Examples.Classes)}`Pos` 的定义] 没有利用 Lean 将 {anchorName all}`Nat` 编译为高效类型的优势。
在运行时，它本质上是一个链表。
或者，可以定义一个子类型，允许在内部使用 Lean 的快速 {anchorName all}`Nat` 类型，如 {ref "subtypes"}[子类型的初始部分] 所述。
在运行时，证明将被擦除。
因为生成的结构体只有一个数据字段，所以它被表示为该字段，这意味着 {anchorName Pos (module := Examples.Classes)}`Pos` 的这种新表示与 {anchorName all}`Nat` 的表示相同。

在证明了定理 {anchorTerm all}`∀ {n k : Nat}, n ≠ 0 → k ≠ 0 → n + k ≠ 0` 之后，为 {anchorName Pos (module := Examples.Classes)}`Pos` 的这种新表示定义 {anchorName all}`ToString` 和 {anchorName all}`Add` 的实例。然后，定义 {anchorName all}`Mul` 的实例，并在此过程中证明任何必要的定理。
