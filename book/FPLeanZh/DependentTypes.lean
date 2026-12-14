module
public import VersoManual
import FPLeanZh.Examples

import FPLeanZh.DependentTypes.IndexedFamilies
import FPLeanZh.DependentTypes.UniversePattern
import FPLeanZh.DependentTypes.TypedQueries
import FPLeanZh.DependentTypes.IndicesParametersUniverses
import FPLeanZh.DependentTypes.Pitfalls
import FPLeanZh.DependentTypes.Summary

open Verso.Genre Manual
open Verso.Code.External

open FPLeanZh

set_option verso.exampleProject "../examples"
set_option verso.exampleModule "Examples.DependentTypes"

#doc (Manual) "使用依值类型编程" =>
%%%
file := "ProgrammingWithDependentTypes"
tag := "programming-with-dependent-types"
%%%

在大多数静态类型编程语言中，类型世界和程序世界之间有一个明确的界限。 类型和程序有不同的语法，并且它们在不同阶段起作用。类型通常在编译阶段被使用，以检查程序是否遵守某些不变量。 程序在运行时阶段被使用，以实际执行计算。当两者互动时，通常是以类型案例运算符的形式，例如 “instance-of” 检查或提供类型检查器无法获得的信息的转换运算符，以在运行时验证。 换句话说，这种交互一般是将类型插入程序世界，使得类型具有一些有限的运行时含义。

Lean 并不严格地区分类型和程序。在 Lean 中，程序可以计算类型，类型可以包含程序。允许程序出现在类型中使得编译阶段可以使用编程语言全部的计算能力。允许函数返回类型则使得类型成为编程过程中的一等参与者。

*依值类型*（Dependent types）是包含非类型表达式的类型。一个常见的依值类型来源是函数的一个命名参数。例如，函数 {anchorName natOrStringThree}`natOrStringThree` 根据传递的 {anchorName natOrStringThree}`Bool` 值返回一个自然数或一个字符串：

```anchor natOrStringThree
def natOrStringThree (b : Bool) : if b then Nat else String :=
  match b with
  | true => (3 : Nat)
  | false => "three"
```

更多依值类型的例子包括：
 * {ref "polymorphism"}[多态性简介] 包含 {anchorName posOrNegThree (module:= Examples.Intro)}`posOrNegThree`，其返回类型取决于参数的值。
 * {ref "literal-numbers"}[{anchorName OfNat (module := Examples.Classes)}`OfNat` 类型类] 取决于使用的特定自然数字面量。
 * {ref "validated-input"}[{anchorName CheckedInput (module := Examples.FunctorApplicativeMonad)}`CheckedInput` 结构] 中依赖于验证发生年份的验证器的例子。
 * {ref "subtypes"}[子类型] 中包含引用特定值的命题。
 * 基本上所有有趣的命题都是包含值的类型，因此是依值类型，包括决定 {ref "props-proofs-indexing"}[数组索引表示法] 有效性的命题。

依值类型大大增加了类型系统的能力。根据参数的值的不同返回不同类型的灵活性使得其他类型系统中很难给出类型的程序可以被接受。同时，依值类型使得类型签名可以表达“函数只能返回特定的值”等概念，使得编译阶段可以检查一些更加严格的不变量。

然而，使用依值类型进行编程是一个非常复杂的问题，需要一些一般函数式编程中不会用到的技能。依值类型编程中很可能出现“设计了一个复杂类型以表达一个非常细致的规范，但是无法写出满足这个类型的程序”之类的问题。当然，这些问题也经常会引发对问题的新的理解，从而得到一个更加细化且可以被满足的类型。虽然本章只是简单介绍使用依值类型编程，但它是一个值得花一整本书专门讨论的深刻主题。

{include 1 FPLeanZh.DependentTypes.IndexedFamilies}

{include 1 FPLeanZh.DependentTypes.UniversePattern}

{include 1 FPLeanZh.DependentTypes.TypedQueries}

{include 1 FPLeanZh.DependentTypes.IndicesParametersUniverses}

{include 1 FPLeanZh.DependentTypes.Pitfalls}

{include 1 FPLeanZh.DependentTypes.Summary}
