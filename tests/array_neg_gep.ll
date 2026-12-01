; RUN: %seadsa %s %cs_dsa --sea-dsa-stats --sea-dsa-type-aware=true 2>&1 | OutputCheck %s -d --comment=";"
; CHECK: 4 number of modified/read nodes
; CHECK: 3 typed nodes
; CHECK: 1 offset-collapsed

; Regression test for LLVM 20+ GEP canonicalization of a[i - 1]:
; InstCombine splits a[i - 1] into a variable-index GEP followed by a negative
; constant byte-offset GEP. On an array node, the negative offset wraps modulo
; the array stride: aligned accesses (@a stride 4, @s stride 8, @t non-pow2
; stride 12) stay non-collapsed sequence nodes, while a misaligned negative
; offset (@u, offset -1 -> wrapped 3 with i32 load) still collapses soundly.

target datalayout = "e-m:e-i64:64-n8:16:32:64-S128"
target triple = "x86_64-unknown-linux-gnu"

%struct.Pair = type { i32, i32 }
%struct.Triple = type { i32, i32, i32 }

@a = internal global [10 x i32] zeroinitializer, align 4
@s = internal global [10 x %struct.Pair] zeroinitializer, align 4
@t = internal global [10 x %struct.Triple] zeroinitializer, align 4
@u = internal global [10 x i32] zeroinitializer, align 4

define i32 @entry(i64 %i) {
  %p1 = getelementptr [4 x i8], ptr @a, i64 %i
  %p2 = getelementptr i8, ptr %p1, i64 -4
  %v1 = load i32, ptr %p2, align 4

  %q1 = getelementptr [8 x i8], ptr @s, i64 %i
  %q2 = getelementptr i8, ptr %q1, i64 -4
  %v2 = load i32, ptr %q2, align 4

  %t1 = getelementptr [12 x i8], ptr @t, i64 %i
  %t2 = getelementptr i8, ptr %t1, i64 -4
  %v3 = load i32, ptr %t2, align 4

  %r1 = getelementptr [4 x i8], ptr @u, i64 %i
  %r2 = getelementptr i8, ptr %r1, i64 -1
  %v4 = load i32, ptr %r2, align 1

  %x1 = add i32 %v1, %v2
  %x2 = add i32 %x1, %v3
  %res = add i32 %x2, %v4
  ret i32 %res
}
