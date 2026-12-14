module
public import VersoManual
import FPLeanZh.Examples



open Verso.Genre Manual
open Verso Code External

open FPLeanZh
example_module Examples.Strings

set_option verso.exampleProject "../examples"

set_option verso.exampleModule "Examples.Strings"

#doc (Manual) "字符、字符串与切片" =>
%%%
file := "Strings"
tag := "chars-strings-slices"
%%%

在 Lean 中，字符串用来存储 Unicode 文本。
具体来说，字符串是字符序列，每个字符都是一个 Unicode 码点。
字符串用双引号括起来，单个字符用单引号括起来。
字符串的类型是 {anchorName names}`String`，字符的类型是 {anchorName names}`Char`。

:::paragraph
可以用 {anchorTerm helloWorld}`++` 运算符拼接字符串：
```anchor helloWorld
#eval "Hello, " ++ "world"
```
```anchorInfo helloWorld
"Hello, world"
```

可以用 {anchorName pushExplicit}`String.push` 在字符串末尾添加一个字符：
```anchor pushExplicit
#eval String.push "Hello" '!'
```
```anchorInfo pushExplicit
"Hello!"
```

调用这个函数时，也可以使用访问结构体字段时用过的{ref "behind-the-scenes"}[点记法]：
```anchor push
#eval "Hello".push '!'
```
```anchorInfo push
"Hello!"
```
:::

# 切片
%%%
tag := "string-slices"
%%%

字符串用一个存放 UTF-8 编码的字节数组表示，同时还会缓存字符总数。
这意味着，即使只删掉一个字符，也可能需要把其余字符全部复制到新的字符串中。

为了让小操作可以灵活组合，许多字符串操作会返回{deftech}_字符串切片_，即某个字符串中的一段。
字符串切片的类型是 {anchorName names}`String.Slice`。
切片保存了对字符串的引用和这一段的起止位置。多个切片可以共享同一个字符串。
例如，去掉前缀的操作会返回一个切片，无需分配新字符串。大部分字符串操作也适用于切片。

例如，{anchorName names}`String.trimAscii` 返回去掉首尾空格、制表符、换行符和回车符后的切片。{anchorName names}`String.drop` 和 {anchorName names}`String.dropEnd` 分别从开头和末尾去掉指定数量的字符。{anchorName names}`String.dropWhile` 和 {anchorName names}`String.dropEndWhile` 则分别从开头和末尾连续去掉与给定模式匹配的字符。
这里的模式与{ref "pattern-matching"}[模式匹配]中的模式有所不同。在字符串 API 中，模式是一个函数参数，指定要查找的字符或子串。
所有返回切片的字符串函数也都能用在切片上，因此可以分步处理字符串，无需在中间步骤复制字符串。

:::paragraph
下面的代码从字符串的两端去掉一些字符，整个过程无需分配中间字符串：
```anchor copy
#eval (("small tortoiseshell".drop 6).dropEnd 5).copy
```
```anchorInfo copy
"tortoise"
```
函数 {anchorName names}`String.Slice.copy` 会把切片所指的那一段复制成一个字符串。
第一次调用 {anchorName names}`String.drop` 得到一个切片，随后调用 {anchorName names}`String.Slice.dropEnd` 得到调整过边界的切片。
最后调用 {anchorName copy}`copy`，才重新得到一个字符串。
:::

切片不会缓存字符总数。
一个字符的 UTF-8 编码可能占用多个字节，因此无法直接从字节数高效地得出切片的字符数。
不过，可以用 {anchorName names}`String.Slice.isEmpty` 判断切片是否为空。

# 匹配
%%%
tag := "string-matching"
%%%

{anchorName names}`String.dropWhile` 和 {anchorName names}`String.dropEndWhile` 等匹配字符串局部内容的函数都有多种重载。
它们接受多种不同的_模式_，每种模式都有自己的子串匹配方式。

:::paragraph
模式可以是一个字符。这时会去掉连续出现的该字符：
```anchor dropEndWhileChar
#eval "red admiral".dropEndWhile 'l'
```
```anchorInfo dropEndWhileChar
red admira
```
输出没有引号，因为结果是一个字符串切片。显示切片时不会在两侧加上引号。
模式也可以是一个字符串。这时会去掉连续出现的完整匹配：
```anchor dropWhileString
#eval "the the butterfly".dropWhile "the "
```
```anchorInfo dropWhileString
butterfly
```
只匹配了一部分的内容会保留下来：
```anchor dropWhileString2
#eval ("a gray grayling".drop 2).dropWhile "gray "
```
```anchorInfo dropWhileString2
grayling
```
模式还可以是一个返回 {anchorName names}`true` 或 {anchorName names}`false` 的函数。
函数会逐个检查字符并将其去掉，直到遇到第一个使函数返回 {anchorName names}`false` 的字符。
这里把切片转换成字符串，以便看清末尾的空格仍然保留着：
```anchor dropEndWhileFun
#eval ("red admiral".dropEndWhile Char.isAlpha).copy
```
```anchorInfo dropEndWhileFun
"red "
```
:::

# 可能遇到的消息
%%%
tag := "string-messages-you-may-meet"
%%%

字符串匹配函数的重载用到了后文才会介绍的{ref "type-classes"}[类型类]和{ref "programming-with-dependent-types"}[依值类型]。
在学习这些特性之前，先学会读懂两条常见的报错会很有帮助。

:::paragraph
调用函数时省略模式会报错：
```anchor dropEndWhileNoArg
#eval "red admiral".dropEndWhile
```
```anchorError dropEndWhileNoArg
don't know how to synthesize implicit argument `ρ`
  @String.dropEndWhile ?m.2 "red admiral"
context:
⊢ Type
```
这条消息表示，由于没有提供模式，Lean 无法确定应该使用哪种模式类型。
提供一个模式即可解决问题。
:::

:::paragraph
如果传入的参数不能用作模式，编译时也会报错：
```anchor dropEndWhileListArg
#eval "12345abcde".dropEndWhile [12]
```
```anchorError dropEndWhileListArg
failed to synthesize instance of type class
  String.Slice.Pattern.BackwardPattern [12]

Hint: Type class instance resolution failures can be inspected with the `set_option trace.Meta.synthInstance true` command.
```
这条消息表示，{anchorName names}`String.dropEndWhile` 没有适用于模式 {anchorTerm dropEndWhileListArg}`[12]` 的重载。
可以改用有效的模式，例如函数、字符或字符串。
:::
