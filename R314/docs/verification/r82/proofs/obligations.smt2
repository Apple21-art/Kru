; 8:identity:add_zero
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x8 () (_ BitVec 8))
(assert
 (and (distinct (bvadd x8 (_ bv0 8)) x8) true))
(check-sat)

; 8:identity:zero_add
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x8 () (_ BitVec 8))
(assert
 (and (distinct (bvadd (_ bv0 8) x8) x8) true))
(check-sat)

; 8:identity:sub_zero
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x8 () (_ BitVec 8))
(assert
 (and (distinct (bvsub x8 (_ bv0 8)) x8) true))
(check-sat)

; 8:identity:mul_one
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x8 () (_ BitVec 8))
(assert
 (and (distinct (bvmul x8 (_ bv1 8)) x8) true))
(check-sat)

; 8:identity:one_mul
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x8 () (_ BitVec 8))
(assert
 (and (distinct (bvmul (_ bv1 8) x8) x8) true))
(check-sat)

; 8:identity:mul_zero
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x8 () (_ BitVec 8))
(assert
 (and (distinct (_ bv0 8) (bvmul x8 (_ bv0 8))) true))
(check-sat)

; 8:identity:zero_mul
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x8 () (_ BitVec 8))
(assert
 (and (distinct (_ bv0 8) (bvmul (_ bv0 8) x8)) true))
(check-sat)

; 8:identity:and_zero
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x8 () (_ BitVec 8))
(assert
 (and (distinct (_ bv0 8) (bvand x8 (_ bv0 8))) true))
(check-sat)

; 8:identity:zero_and
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x8 () (_ BitVec 8))
(assert
 (and (distinct (_ bv0 8) (bvand (_ bv0 8) x8)) true))
(check-sat)

; 8:identity:xor_zero
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x8 () (_ BitVec 8))
(assert
 (and (distinct (bvxor x8 (_ bv0 8)) x8) true))
(check-sat)

; 8:identity:zero_xor
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x8 () (_ BitVec 8))
(assert
 (and (distinct (bvxor (_ bv0 8) x8) x8) true))
(check-sat)

; 8:identity:or_zero
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x8 () (_ BitVec 8))
(assert
 (and (distinct (bvor x8 (_ bv0 8)) x8) true))
(check-sat)

; 8:identity:zero_or
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x8 () (_ BitVec 8))
(assert
 (and (distinct (bvor (_ bv0 8) x8) x8) true))
(check-sat)

; 8:identity:self_sub
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x8 () (_ BitVec 8))
(assert
 (let ((?x24 (bvsub x8 x8)))
(and (distinct (_ bv0 8) ?x24) true)))
(check-sat)

; 8:identity:self_xor
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x8 () (_ BitVec 8))
(assert
 (let ((?x25 (bvxor x8 x8)))
(and (distinct (_ bv0 8) ?x25) true)))
(check-sat)

; 8:identity:self_and
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x8 () (_ BitVec 8))
(assert
 (let ((?x26 (bvand x8 x8)))
(and (distinct ?x26 x8) true)))
(check-sat)

; 8:identity:self_or
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x8 () (_ BitVec 8))
(assert
 (let ((?x27 (bvor x8 x8)))
(and (distinct ?x27 x8) true)))
(check-sat)

; 8:join:0:0
(reset)
; benchmark generated from python API
(set-info :status unknown)
(assert
 (let (($x46 (not true)))
(and (or true true) $x46)))
(check-sat)

; 8:transfer:add:0:0
(reset)
; benchmark generated from python API
(set-info :status unknown)
(assert
 (let (($x46 (not true)))
(and (and true true) $x46)))
(check-sat)

; 8:transfer:sub:0:0
(reset)
; benchmark generated from python API
(set-info :status unknown)
(assert
 (let (($x46 (not true)))
(and (and true true) $x46)))
(check-sat)

; 8:transfer:mul:0:0
(reset)
; benchmark generated from python API
(set-info :status unknown)
(assert
 (let (($x46 (not true)))
(and (and true true) $x46)))
(check-sat)

; 8:transfer:and:0:0
(reset)
; benchmark generated from python API
(set-info :status unknown)
(assert
 (let (($x46 (not true)))
(and (and true true) $x46)))
(check-sat)

; 8:transfer:xor:0:0
(reset)
; benchmark generated from python API
(set-info :status unknown)
(assert
 (let (($x46 (not true)))
(and (and true true) $x46)))
(check-sat)

; 8:transfer:or:0:0
(reset)
; benchmark generated from python API
(set-info :status unknown)
(assert
 (let (($x46 (not true)))
(and (and true true) $x46)))
(check-sat)

; 8:join:0:1
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x8 () (_ BitVec 8))
(declare-fun xi8 () Bool)
(assert
 (let (($x46 (not true)))
(and (or true (and xi8 (= x8 (_ bv0 8)))) $x46)))
(check-sat)

; 8:transfer:add:0:1
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y8 () (_ BitVec 8))
(declare-fun yi8 () Bool)
(assert
 (let (($x46 (not true)))
(and (and true (and yi8 (= y8 (_ bv0 8)))) $x46)))
(check-sat)

; 8:transfer:sub:0:1
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y8 () (_ BitVec 8))
(declare-fun yi8 () Bool)
(assert
 (let (($x46 (not true)))
(and (and true (and yi8 (= y8 (_ bv0 8)))) $x46)))
(check-sat)

; 8:transfer:mul:0:1
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y8 () (_ BitVec 8))
(declare-fun yi8 () Bool)
(assert
 (let (($x46 (not true)))
(and (and true (and yi8 (= y8 (_ bv0 8)))) $x46)))
(check-sat)

; 8:transfer:and:0:1
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y8 () (_ BitVec 8))
(declare-fun yi8 () Bool)
(assert
 (let (($x46 (not true)))
(and (and true (and yi8 (= y8 (_ bv0 8)))) $x46)))
(check-sat)

; 8:transfer:xor:0:1
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y8 () (_ BitVec 8))
(declare-fun yi8 () Bool)
(assert
 (let (($x46 (not true)))
(and (and true (and yi8 (= y8 (_ bv0 8)))) $x46)))
(check-sat)

; 8:transfer:or:0:1
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y8 () (_ BitVec 8))
(declare-fun yi8 () Bool)
(assert
 (let (($x46 (not true)))
(and (and true (and yi8 (= y8 (_ bv0 8)))) $x46)))
(check-sat)

; 8:join:0:2
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x8 () (_ BitVec 8))
(declare-fun xi8 () Bool)
(assert
 (let (($x46 (not true)))
(and (or true (and xi8 (= x8 (_ bv1 8)))) $x46)))
(check-sat)

; 8:transfer:add:0:2
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y8 () (_ BitVec 8))
(declare-fun yi8 () Bool)
(assert
 (let (($x46 (not true)))
(and (and true (and yi8 (= y8 (_ bv1 8)))) $x46)))
(check-sat)

; 8:transfer:sub:0:2
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y8 () (_ BitVec 8))
(declare-fun yi8 () Bool)
(assert
 (let (($x46 (not true)))
(and (and true (and yi8 (= y8 (_ bv1 8)))) $x46)))
(check-sat)

; 8:transfer:mul:0:2
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y8 () (_ BitVec 8))
(declare-fun yi8 () Bool)
(assert
 (let (($x46 (not true)))
(and (and true (and yi8 (= y8 (_ bv1 8)))) $x46)))
(check-sat)

; 8:transfer:and:0:2
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y8 () (_ BitVec 8))
(declare-fun yi8 () Bool)
(assert
 (let (($x46 (not true)))
(and (and true (and yi8 (= y8 (_ bv1 8)))) $x46)))
(check-sat)

; 8:transfer:xor:0:2
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y8 () (_ BitVec 8))
(declare-fun yi8 () Bool)
(assert
 (let (($x46 (not true)))
(and (and true (and yi8 (= y8 (_ bv1 8)))) $x46)))
(check-sat)

; 8:transfer:or:0:2
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y8 () (_ BitVec 8))
(declare-fun yi8 () Bool)
(assert
 (let (($x46 (not true)))
(and (and true (and yi8 (= y8 (_ bv1 8)))) $x46)))
(check-sat)

; 8:join:0:3
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun xi8 () Bool)
(assert
 (let (($x46 (not true)))
(and (or true xi8) $x46)))
(check-sat)

; 8:transfer:add:0:3
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun yi8 () Bool)
(assert
 (let (($x46 (not true)))
(and (and true yi8) $x46)))
(check-sat)

; 8:transfer:sub:0:3
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun yi8 () Bool)
(assert
 (let (($x46 (not true)))
(and (and true yi8) $x46)))
(check-sat)

; 8:transfer:mul:0:3
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun yi8 () Bool)
(assert
 (let (($x46 (not true)))
(and (and true yi8) $x46)))
(check-sat)

; 8:transfer:and:0:3
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun yi8 () Bool)
(assert
 (let (($x46 (not true)))
(and (and true yi8) $x46)))
(check-sat)

; 8:transfer:xor:0:3
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun yi8 () Bool)
(assert
 (let (($x46 (not true)))
(and (and true yi8) $x46)))
(check-sat)

; 8:transfer:or:0:3
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun yi8 () Bool)
(assert
 (let (($x46 (not true)))
(and (and true yi8) $x46)))
(check-sat)

; 8:same:add:0
(reset)
; benchmark generated from python API
(set-info :status unknown)
(assert
 (let (($x46 (not true)))
(and true $x46)))
(check-sat)

; 8:same:sub:0
(reset)
; benchmark generated from python API
(set-info :status unknown)
(assert
 (let (($x46 (not true)))
(and true $x46)))
(check-sat)

; 8:same:mul:0
(reset)
; benchmark generated from python API
(set-info :status unknown)
(assert
 (let (($x46 (not true)))
(and true $x46)))
(check-sat)

; 8:same:and:0
(reset)
; benchmark generated from python API
(set-info :status unknown)
(assert
 (let (($x46 (not true)))
(and true $x46)))
(check-sat)

; 8:same:xor:0
(reset)
; benchmark generated from python API
(set-info :status unknown)
(assert
 (let (($x46 (not true)))
(and true $x46)))
(check-sat)

; 8:same:or:0
(reset)
; benchmark generated from python API
(set-info :status unknown)
(assert
 (let (($x46 (not true)))
(and true $x46)))
(check-sat)

; 8:join:1:0
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x8 () (_ BitVec 8))
(declare-fun xi8 () Bool)
(assert
 (let (($x46 (not true)))
(and (or (and xi8 (= x8 (_ bv0 8))) true) $x46)))
(check-sat)

; 8:transfer:add:1:0
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x8 () (_ BitVec 8))
(declare-fun xi8 () Bool)
(assert
 (let (($x46 (not true)))
(and (and (and xi8 (= x8 (_ bv0 8))) true) $x46)))
(check-sat)

; 8:transfer:sub:1:0
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x8 () (_ BitVec 8))
(declare-fun xi8 () Bool)
(assert
 (let (($x46 (not true)))
(and (and (and xi8 (= x8 (_ bv0 8))) true) $x46)))
(check-sat)

; 8:transfer:mul:1:0
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x8 () (_ BitVec 8))
(declare-fun xi8 () Bool)
(assert
 (let (($x46 (not true)))
(and (and (and xi8 (= x8 (_ bv0 8))) true) $x46)))
(check-sat)

; 8:transfer:and:1:0
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x8 () (_ BitVec 8))
(declare-fun xi8 () Bool)
(assert
 (let (($x46 (not true)))
(and (and (and xi8 (= x8 (_ bv0 8))) true) $x46)))
(check-sat)

; 8:transfer:xor:1:0
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x8 () (_ BitVec 8))
(declare-fun xi8 () Bool)
(assert
 (let (($x46 (not true)))
(and (and (and xi8 (= x8 (_ bv0 8))) true) $x46)))
(check-sat)

; 8:transfer:or:1:0
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x8 () (_ BitVec 8))
(declare-fun xi8 () Bool)
(assert
 (let (($x46 (not true)))
(and (and (and xi8 (= x8 (_ bv0 8))) true) $x46)))
(check-sat)

; 8:join:1:1
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x8 () (_ BitVec 8))
(declare-fun xi8 () Bool)
(assert
 (let (($x51 (= x8 (_ bv0 8))))
(let (($x49 (and xi8 $x51)))
(let (($x74 (not $x49)))
(and (or $x49 $x49) $x74)))))
(check-sat)

; 8:transfer:add:1:1
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y8 () (_ BitVec 8))
(declare-fun x8 () (_ BitVec 8))
(declare-fun yi8 () Bool)
(declare-fun xi8 () Bool)
(assert
 (let (($x54 (= y8 (_ bv0 8))))
(let (($x55 (and yi8 $x54)))
(let (($x51 (= x8 (_ bv0 8))))
(let (($x49 (and xi8 $x51)))
(let (($x78 (and $x49 $x55)))
(and $x78 (not (and (and xi8 yi8) (= (bvadd x8 y8) (_ bv0 8)))))))))))
(check-sat)

; 8:transfer:sub:1:1
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y8 () (_ BitVec 8))
(declare-fun x8 () (_ BitVec 8))
(declare-fun yi8 () Bool)
(declare-fun xi8 () Bool)
(assert
 (let (($x88 (not (and (and xi8 yi8) (= (bvsub x8 y8) (_ bv0 8))))))
(let (($x54 (= y8 (_ bv0 8))))
(let (($x55 (and yi8 $x54)))
(let (($x51 (= x8 (_ bv0 8))))
(let (($x49 (and xi8 $x51)))
(let (($x78 (and $x49 $x55)))
(and $x78 $x88))))))))
(check-sat)

; 8:transfer:mul:1:1
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y8 () (_ BitVec 8))
(declare-fun x8 () (_ BitVec 8))
(declare-fun yi8 () Bool)
(declare-fun xi8 () Bool)
(assert
 (let (($x93 (not (and (and xi8 yi8) (= (bvmul x8 y8) (_ bv0 8))))))
(let (($x54 (= y8 (_ bv0 8))))
(let (($x55 (and yi8 $x54)))
(let (($x51 (= x8 (_ bv0 8))))
(let (($x49 (and xi8 $x51)))
(let (($x78 (and $x49 $x55)))
(and $x78 $x93))))))))
(check-sat)

; 8:transfer:and:1:1
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y8 () (_ BitVec 8))
(declare-fun x8 () (_ BitVec 8))
(declare-fun yi8 () Bool)
(declare-fun xi8 () Bool)
(assert
 (let (($x98 (not (and (and xi8 yi8) (= (bvand x8 y8) (_ bv0 8))))))
(let (($x54 (= y8 (_ bv0 8))))
(let (($x55 (and yi8 $x54)))
(let (($x51 (= x8 (_ bv0 8))))
(let (($x49 (and xi8 $x51)))
(let (($x78 (and $x49 $x55)))
(and $x78 $x98))))))))
(check-sat)

; 8:transfer:xor:1:1
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y8 () (_ BitVec 8))
(declare-fun x8 () (_ BitVec 8))
(declare-fun yi8 () Bool)
(declare-fun xi8 () Bool)
(assert
 (let (($x103 (not (and (and xi8 yi8) (= (bvxor x8 y8) (_ bv0 8))))))
(let (($x54 (= y8 (_ bv0 8))))
(let (($x55 (and yi8 $x54)))
(let (($x51 (= x8 (_ bv0 8))))
(let (($x49 (and xi8 $x51)))
(let (($x78 (and $x49 $x55)))
(and $x78 $x103))))))))
(check-sat)

; 8:transfer:or:1:1
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y8 () (_ BitVec 8))
(declare-fun x8 () (_ BitVec 8))
(declare-fun yi8 () Bool)
(declare-fun xi8 () Bool)
(assert
 (let (($x54 (= y8 (_ bv0 8))))
(let (($x55 (and yi8 $x54)))
(let (($x51 (= x8 (_ bv0 8))))
(let (($x49 (and xi8 $x51)))
(let (($x78 (and $x49 $x55)))
(and $x78 (not (and (and xi8 yi8) (= (bvor x8 y8) (_ bv0 8)))))))))))
(check-sat)

; 8:join:1:2
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun xi8 () Bool)
(declare-fun x8 () (_ BitVec 8))
(assert
 (let (($x111 (not xi8)))
(let (($x57 (and xi8 (= x8 (_ bv1 8)))))
(let (($x49 (and xi8 (= x8 (_ bv0 8)))))
(let (($x110 (or $x49 $x57)))
(and $x110 $x111))))))
(check-sat)

; 8:transfer:add:1:2
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y8 () (_ BitVec 8))
(declare-fun x8 () (_ BitVec 8))
(declare-fun yi8 () Bool)
(declare-fun xi8 () Bool)
(assert
 (let (($x116 (not (and (and xi8 yi8) (= (bvadd x8 y8) (_ bv1 8))))))
(let (($x62 (= y8 (_ bv1 8))))
(let (($x63 (and yi8 $x62)))
(let (($x51 (= x8 (_ bv0 8))))
(let (($x49 (and xi8 $x51)))
(let (($x113 (and $x49 $x63)))
(and $x113 $x116))))))))
(check-sat)

; 8:transfer:sub:1:2
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun yi8 () Bool)
(declare-fun xi8 () Bool)
(declare-fun y8 () (_ BitVec 8))
(declare-fun x8 () (_ BitVec 8))
(assert
 (let (($x80 (and xi8 yi8)))
(let (($x118 (not $x80)))
(let (($x62 (= y8 (_ bv1 8))))
(let (($x63 (and yi8 $x62)))
(let (($x51 (= x8 (_ bv0 8))))
(let (($x49 (and xi8 $x51)))
(let (($x113 (and $x49 $x63)))
(and $x113 $x118)))))))))
(check-sat)

; 8:transfer:mul:1:2
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y8 () (_ BitVec 8))
(declare-fun x8 () (_ BitVec 8))
(declare-fun yi8 () Bool)
(declare-fun xi8 () Bool)
(assert
 (let (($x93 (not (and (and xi8 yi8) (= (bvmul x8 y8) (_ bv0 8))))))
(let (($x62 (= y8 (_ bv1 8))))
(let (($x63 (and yi8 $x62)))
(let (($x51 (= x8 (_ bv0 8))))
(let (($x49 (and xi8 $x51)))
(let (($x113 (and $x49 $x63)))
(and $x113 $x93))))))))
(check-sat)

; 8:transfer:and:1:2
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y8 () (_ BitVec 8))
(declare-fun x8 () (_ BitVec 8))
(declare-fun yi8 () Bool)
(declare-fun xi8 () Bool)
(assert
 (let (($x98 (not (and (and xi8 yi8) (= (bvand x8 y8) (_ bv0 8))))))
(let (($x62 (= y8 (_ bv1 8))))
(let (($x63 (and yi8 $x62)))
(let (($x51 (= x8 (_ bv0 8))))
(let (($x49 (and xi8 $x51)))
(let (($x113 (and $x49 $x63)))
(and $x113 $x98))))))))
(check-sat)

; 8:transfer:xor:1:2
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y8 () (_ BitVec 8))
(declare-fun x8 () (_ BitVec 8))
(declare-fun yi8 () Bool)
(declare-fun xi8 () Bool)
(assert
 (let (($x124 (not (and (and xi8 yi8) (= (bvxor x8 y8) (_ bv1 8))))))
(let (($x62 (= y8 (_ bv1 8))))
(let (($x63 (and yi8 $x62)))
(let (($x51 (= x8 (_ bv0 8))))
(let (($x49 (and xi8 $x51)))
(let (($x113 (and $x49 $x63)))
(and $x113 $x124))))))))
(check-sat)

; 8:transfer:or:1:2
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y8 () (_ BitVec 8))
(declare-fun x8 () (_ BitVec 8))
(declare-fun yi8 () Bool)
(declare-fun xi8 () Bool)
(assert
 (let (($x128 (not (and (and xi8 yi8) (= (bvor x8 y8) (_ bv1 8))))))
(let (($x62 (= y8 (_ bv1 8))))
(let (($x63 (and yi8 $x62)))
(let (($x51 (= x8 (_ bv0 8))))
(let (($x49 (and xi8 $x51)))
(let (($x113 (and $x49 $x63)))
(and $x113 $x128))))))))
(check-sat)

; 8:join:1:3
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun xi8 () Bool)
(declare-fun x8 () (_ BitVec 8))
(assert
 (let (($x111 (not xi8)))
(and (or (and xi8 (= x8 (_ bv0 8))) xi8) $x111)))
(check-sat)

; 8:transfer:add:1:3
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun yi8 () Bool)
(declare-fun xi8 () Bool)
(declare-fun x8 () (_ BitVec 8))
(assert
 (let (($x80 (and xi8 yi8)))
(let (($x118 (not $x80)))
(let (($x51 (= x8 (_ bv0 8))))
(let (($x49 (and xi8 $x51)))
(let (($x132 (and $x49 yi8)))
(and $x132 $x118)))))))
(check-sat)

; 8:transfer:sub:1:3
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun yi8 () Bool)
(declare-fun xi8 () Bool)
(declare-fun x8 () (_ BitVec 8))
(assert
 (let (($x80 (and xi8 yi8)))
(let (($x118 (not $x80)))
(let (($x51 (= x8 (_ bv0 8))))
(let (($x49 (and xi8 $x51)))
(let (($x132 (and $x49 yi8)))
(and $x132 $x118)))))))
(check-sat)

; 8:transfer:mul:1:3
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y8 () (_ BitVec 8))
(declare-fun x8 () (_ BitVec 8))
(declare-fun yi8 () Bool)
(declare-fun xi8 () Bool)
(assert
 (let (($x93 (not (and (and xi8 yi8) (= (bvmul x8 y8) (_ bv0 8))))))
(let (($x51 (= x8 (_ bv0 8))))
(let (($x49 (and xi8 $x51)))
(let (($x132 (and $x49 yi8)))
(and $x132 $x93))))))
(check-sat)

; 8:transfer:and:1:3
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y8 () (_ BitVec 8))
(declare-fun x8 () (_ BitVec 8))
(declare-fun yi8 () Bool)
(declare-fun xi8 () Bool)
(assert
 (let (($x98 (not (and (and xi8 yi8) (= (bvand x8 y8) (_ bv0 8))))))
(let (($x51 (= x8 (_ bv0 8))))
(let (($x49 (and xi8 $x51)))
(let (($x132 (and $x49 yi8)))
(and $x132 $x98))))))
(check-sat)

; 8:transfer:xor:1:3
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun yi8 () Bool)
(declare-fun xi8 () Bool)
(declare-fun x8 () (_ BitVec 8))
(assert
 (let (($x80 (and xi8 yi8)))
(let (($x118 (not $x80)))
(let (($x51 (= x8 (_ bv0 8))))
(let (($x49 (and xi8 $x51)))
(let (($x132 (and $x49 yi8)))
(and $x132 $x118)))))))
(check-sat)

; 8:transfer:or:1:3
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun yi8 () Bool)
(declare-fun xi8 () Bool)
(declare-fun x8 () (_ BitVec 8))
(assert
 (let (($x80 (and xi8 yi8)))
(let (($x118 (not $x80)))
(let (($x51 (= x8 (_ bv0 8))))
(let (($x49 (and xi8 $x51)))
(let (($x132 (and $x49 yi8)))
(and $x132 $x118)))))))
(check-sat)

; 8:same:add:1
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x8 () (_ BitVec 8))
(declare-fun xi8 () Bool)
(assert
 (let (($x51 (= x8 (_ bv0 8))))
(let (($x49 (and xi8 $x51)))
(and $x49 (not (and xi8 (= (bvadd x8 x8) (_ bv0 8))))))))
(check-sat)

; 8:same:sub:1
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x8 () (_ BitVec 8))
(declare-fun xi8 () Bool)
(assert
 (let (($x143 (not (and xi8 (= (bvsub x8 x8) (_ bv0 8))))))
(let (($x49 (and xi8 (= x8 (_ bv0 8)))))
(and $x49 $x143))))
(check-sat)

; 8:same:mul:1
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x8 () (_ BitVec 8))
(declare-fun xi8 () Bool)
(assert
 (let (($x148 (not (and xi8 (= (bvmul x8 x8) (_ bv0 8))))))
(let (($x51 (= x8 (_ bv0 8))))
(let (($x49 (and xi8 $x51)))
(and $x49 $x148)))))
(check-sat)

; 8:same:and:1
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x8 () (_ BitVec 8))
(declare-fun xi8 () Bool)
(assert
 (let (($x51 (= x8 (_ bv0 8))))
(let (($x49 (and xi8 $x51)))
(and $x49 (not (and xi8 (= (bvand x8 x8) (_ bv0 8))))))))
(check-sat)

; 8:same:xor:1
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x8 () (_ BitVec 8))
(declare-fun xi8 () Bool)
(assert
 (let (($x156 (not (and xi8 (= (bvxor x8 x8) (_ bv0 8))))))
(let (($x49 (and xi8 (= x8 (_ bv0 8)))))
(and $x49 $x156))))
(check-sat)

; 8:same:or:1
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x8 () (_ BitVec 8))
(declare-fun xi8 () Bool)
(assert
 (let (($x51 (= x8 (_ bv0 8))))
(let (($x49 (and xi8 $x51)))
(and $x49 (not (and xi8 (= (bvor x8 x8) (_ bv0 8))))))))
(check-sat)

; 8:join:2:0
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x8 () (_ BitVec 8))
(declare-fun xi8 () Bool)
(assert
 (let (($x46 (not true)))
(and (or (and xi8 (= x8 (_ bv1 8))) true) $x46)))
(check-sat)

; 8:transfer:add:2:0
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x8 () (_ BitVec 8))
(declare-fun xi8 () Bool)
(assert
 (let (($x46 (not true)))
(and (and (and xi8 (= x8 (_ bv1 8))) true) $x46)))
(check-sat)

; 8:transfer:sub:2:0
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x8 () (_ BitVec 8))
(declare-fun xi8 () Bool)
(assert
 (let (($x46 (not true)))
(and (and (and xi8 (= x8 (_ bv1 8))) true) $x46)))
(check-sat)

; 8:transfer:mul:2:0
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x8 () (_ BitVec 8))
(declare-fun xi8 () Bool)
(assert
 (let (($x46 (not true)))
(and (and (and xi8 (= x8 (_ bv1 8))) true) $x46)))
(check-sat)

; 8:transfer:and:2:0
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x8 () (_ BitVec 8))
(declare-fun xi8 () Bool)
(assert
 (let (($x46 (not true)))
(and (and (and xi8 (= x8 (_ bv1 8))) true) $x46)))
(check-sat)

; 8:transfer:xor:2:0
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x8 () (_ BitVec 8))
(declare-fun xi8 () Bool)
(assert
 (let (($x46 (not true)))
(and (and (and xi8 (= x8 (_ bv1 8))) true) $x46)))
(check-sat)

; 8:transfer:or:2:0
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x8 () (_ BitVec 8))
(declare-fun xi8 () Bool)
(assert
 (let (($x46 (not true)))
(and (and (and xi8 (= x8 (_ bv1 8))) true) $x46)))
(check-sat)

; 8:join:2:1
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun xi8 () Bool)
(declare-fun x8 () (_ BitVec 8))
(assert
 (let (($x111 (not xi8)))
(and (or (and xi8 (= x8 (_ bv1 8))) (and xi8 (= x8 (_ bv0 8)))) $x111)))
(check-sat)

; 8:transfer:add:2:1
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y8 () (_ BitVec 8))
(declare-fun x8 () (_ BitVec 8))
(declare-fun yi8 () Bool)
(declare-fun xi8 () Bool)
(assert
 (let (($x116 (not (and (and xi8 yi8) (= (bvadd x8 y8) (_ bv1 8))))))
(let (($x54 (= y8 (_ bv0 8))))
(let (($x55 (and yi8 $x54)))
(let (($x59 (= x8 (_ bv1 8))))
(let (($x57 (and xi8 $x59)))
(let (($x168 (and $x57 $x55)))
(and $x168 $x116))))))))
(check-sat)

; 8:transfer:sub:2:1
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y8 () (_ BitVec 8))
(declare-fun x8 () (_ BitVec 8))
(declare-fun yi8 () Bool)
(declare-fun xi8 () Bool)
(assert
 (let (($x54 (= y8 (_ bv0 8))))
(let (($x55 (and yi8 $x54)))
(let (($x59 (= x8 (_ bv1 8))))
(let (($x57 (and xi8 $x59)))
(let (($x168 (and $x57 $x55)))
(and $x168 (not (and (and xi8 yi8) (= (bvsub x8 y8) (_ bv1 8)))))))))))
(check-sat)

; 8:transfer:mul:2:1
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y8 () (_ BitVec 8))
(declare-fun x8 () (_ BitVec 8))
(declare-fun yi8 () Bool)
(declare-fun xi8 () Bool)
(assert
 (let (($x93 (not (and (and xi8 yi8) (= (bvmul x8 y8) (_ bv0 8))))))
(let (($x54 (= y8 (_ bv0 8))))
(let (($x55 (and yi8 $x54)))
(let (($x59 (= x8 (_ bv1 8))))
(let (($x57 (and xi8 $x59)))
(let (($x168 (and $x57 $x55)))
(and $x168 $x93))))))))
(check-sat)

; 8:transfer:and:2:1
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y8 () (_ BitVec 8))
(declare-fun x8 () (_ BitVec 8))
(declare-fun yi8 () Bool)
(declare-fun xi8 () Bool)
(assert
 (let (($x98 (not (and (and xi8 yi8) (= (bvand x8 y8) (_ bv0 8))))))
(let (($x54 (= y8 (_ bv0 8))))
(let (($x55 (and yi8 $x54)))
(let (($x59 (= x8 (_ bv1 8))))
(let (($x57 (and xi8 $x59)))
(let (($x168 (and $x57 $x55)))
(and $x168 $x98))))))))
(check-sat)

; 8:transfer:xor:2:1
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y8 () (_ BitVec 8))
(declare-fun x8 () (_ BitVec 8))
(declare-fun yi8 () Bool)
(declare-fun xi8 () Bool)
(assert
 (let (($x124 (not (and (and xi8 yi8) (= (bvxor x8 y8) (_ bv1 8))))))
(let (($x54 (= y8 (_ bv0 8))))
(let (($x55 (and yi8 $x54)))
(let (($x59 (= x8 (_ bv1 8))))
(let (($x57 (and xi8 $x59)))
(let (($x168 (and $x57 $x55)))
(and $x168 $x124))))))))
(check-sat)

; 8:transfer:or:2:1
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y8 () (_ BitVec 8))
(declare-fun x8 () (_ BitVec 8))
(declare-fun yi8 () Bool)
(declare-fun xi8 () Bool)
(assert
 (let (($x128 (not (and (and xi8 yi8) (= (bvor x8 y8) (_ bv1 8))))))
(let (($x54 (= y8 (_ bv0 8))))
(let (($x55 (and yi8 $x54)))
(let (($x59 (= x8 (_ bv1 8))))
(let (($x57 (and xi8 $x59)))
(let (($x168 (and $x57 $x55)))
(and $x168 $x128))))))))
(check-sat)

; 8:join:2:2
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x8 () (_ BitVec 8))
(declare-fun xi8 () Bool)
(assert
 (let (($x59 (= x8 (_ bv1 8))))
(let (($x57 (and xi8 $x59)))
(let (($x179 (not $x57)))
(and (or $x57 $x57) $x179)))))
(check-sat)

; 8:transfer:add:2:2
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun yi8 () Bool)
(declare-fun xi8 () Bool)
(declare-fun y8 () (_ BitVec 8))
(declare-fun x8 () (_ BitVec 8))
(assert
 (let (($x80 (and xi8 yi8)))
(let (($x118 (not $x80)))
(let (($x62 (= y8 (_ bv1 8))))
(let (($x63 (and yi8 $x62)))
(let (($x59 (= x8 (_ bv1 8))))
(let (($x57 (and xi8 $x59)))
(let (($x181 (and $x57 $x63)))
(and $x181 $x118)))))))))
(check-sat)

; 8:transfer:sub:2:2
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y8 () (_ BitVec 8))
(declare-fun x8 () (_ BitVec 8))
(declare-fun yi8 () Bool)
(declare-fun xi8 () Bool)
(assert
 (let (($x88 (not (and (and xi8 yi8) (= (bvsub x8 y8) (_ bv0 8))))))
(let (($x62 (= y8 (_ bv1 8))))
(let (($x63 (and yi8 $x62)))
(let (($x59 (= x8 (_ bv1 8))))
(let (($x57 (and xi8 $x59)))
(let (($x181 (and $x57 $x63)))
(and $x181 $x88))))))))
(check-sat)

; 8:transfer:mul:2:2
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y8 () (_ BitVec 8))
(declare-fun x8 () (_ BitVec 8))
(declare-fun yi8 () Bool)
(declare-fun xi8 () Bool)
(assert
 (let (($x62 (= y8 (_ bv1 8))))
(let (($x63 (and yi8 $x62)))
(let (($x59 (= x8 (_ bv1 8))))
(let (($x57 (and xi8 $x59)))
(let (($x181 (and $x57 $x63)))
(and $x181 (not (and (and xi8 yi8) (= (bvmul x8 y8) (_ bv1 8)))))))))))
(check-sat)

; 8:transfer:and:2:2
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y8 () (_ BitVec 8))
(declare-fun x8 () (_ BitVec 8))
(declare-fun yi8 () Bool)
(declare-fun xi8 () Bool)
(assert
 (let (($x62 (= y8 (_ bv1 8))))
(let (($x63 (and yi8 $x62)))
(let (($x59 (= x8 (_ bv1 8))))
(let (($x57 (and xi8 $x59)))
(let (($x181 (and $x57 $x63)))
(and $x181 (not (and (and xi8 yi8) (= (bvand x8 y8) (_ bv1 8)))))))))))
(check-sat)

; 8:transfer:xor:2:2
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y8 () (_ BitVec 8))
(declare-fun x8 () (_ BitVec 8))
(declare-fun yi8 () Bool)
(declare-fun xi8 () Bool)
(assert
 (let (($x103 (not (and (and xi8 yi8) (= (bvxor x8 y8) (_ bv0 8))))))
(let (($x62 (= y8 (_ bv1 8))))
(let (($x63 (and yi8 $x62)))
(let (($x59 (= x8 (_ bv1 8))))
(let (($x57 (and xi8 $x59)))
(let (($x181 (and $x57 $x63)))
(and $x181 $x103))))))))
(check-sat)

; 8:transfer:or:2:2
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y8 () (_ BitVec 8))
(declare-fun x8 () (_ BitVec 8))
(declare-fun yi8 () Bool)
(declare-fun xi8 () Bool)
(assert
 (let (($x128 (not (and (and xi8 yi8) (= (bvor x8 y8) (_ bv1 8))))))
(let (($x62 (= y8 (_ bv1 8))))
(let (($x63 (and yi8 $x62)))
(let (($x59 (= x8 (_ bv1 8))))
(let (($x57 (and xi8 $x59)))
(let (($x181 (and $x57 $x63)))
(and $x181 $x128))))))))
(check-sat)

; 8:join:2:3
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun xi8 () Bool)
(declare-fun x8 () (_ BitVec 8))
(assert
 (let (($x111 (not xi8)))
(and (or (and xi8 (= x8 (_ bv1 8))) xi8) $x111)))
(check-sat)

; 8:transfer:add:2:3
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun yi8 () Bool)
(declare-fun xi8 () Bool)
(declare-fun x8 () (_ BitVec 8))
(assert
 (let (($x80 (and xi8 yi8)))
(let (($x118 (not $x80)))
(and (and (and xi8 (= x8 (_ bv1 8))) yi8) $x118))))
(check-sat)

; 8:transfer:sub:2:3
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun yi8 () Bool)
(declare-fun xi8 () Bool)
(declare-fun x8 () (_ BitVec 8))
(assert
 (let (($x80 (and xi8 yi8)))
(let (($x118 (not $x80)))
(and (and (and xi8 (= x8 (_ bv1 8))) yi8) $x118))))
(check-sat)

; 8:transfer:mul:2:3
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun yi8 () Bool)
(declare-fun xi8 () Bool)
(declare-fun x8 () (_ BitVec 8))
(assert
 (let (($x80 (and xi8 yi8)))
(let (($x118 (not $x80)))
(and (and (and xi8 (= x8 (_ bv1 8))) yi8) $x118))))
(check-sat)

; 8:transfer:and:2:3
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun yi8 () Bool)
(declare-fun xi8 () Bool)
(declare-fun x8 () (_ BitVec 8))
(assert
 (let (($x80 (and xi8 yi8)))
(let (($x118 (not $x80)))
(and (and (and xi8 (= x8 (_ bv1 8))) yi8) $x118))))
(check-sat)

; 8:transfer:xor:2:3
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun yi8 () Bool)
(declare-fun xi8 () Bool)
(declare-fun x8 () (_ BitVec 8))
(assert
 (let (($x80 (and xi8 yi8)))
(let (($x118 (not $x80)))
(and (and (and xi8 (= x8 (_ bv1 8))) yi8) $x118))))
(check-sat)

; 8:transfer:or:2:3
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun yi8 () Bool)
(declare-fun xi8 () Bool)
(declare-fun x8 () (_ BitVec 8))
(assert
 (let (($x80 (and xi8 yi8)))
(let (($x118 (not $x80)))
(and (and (and xi8 (= x8 (_ bv1 8))) yi8) $x118))))
(check-sat)

; 8:same:add:2
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun xi8 () Bool)
(declare-fun x8 () (_ BitVec 8))
(assert
 (let (($x111 (not xi8)))
(let (($x57 (and xi8 (= x8 (_ bv1 8)))))
(and $x57 $x111))))
(check-sat)

; 8:same:sub:2
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x8 () (_ BitVec 8))
(declare-fun xi8 () Bool)
(assert
 (let (($x143 (not (and xi8 (= (bvsub x8 x8) (_ bv0 8))))))
(let (($x57 (and xi8 (= x8 (_ bv1 8)))))
(and $x57 $x143))))
(check-sat)

; 8:same:mul:2
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x8 () (_ BitVec 8))
(declare-fun xi8 () Bool)
(assert
 (let (($x202 (not (and xi8 (= (bvmul x8 x8) (_ bv1 8))))))
(let (($x59 (= x8 (_ bv1 8))))
(let (($x57 (and xi8 $x59)))
(and $x57 $x202)))))
(check-sat)

; 8:same:and:2
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x8 () (_ BitVec 8))
(declare-fun xi8 () Bool)
(assert
 (let (($x59 (= x8 (_ bv1 8))))
(let (($x57 (and xi8 $x59)))
(and $x57 (not (and xi8 (= (bvand x8 x8) (_ bv1 8))))))))
(check-sat)

; 8:same:xor:2
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x8 () (_ BitVec 8))
(declare-fun xi8 () Bool)
(assert
 (let (($x156 (not (and xi8 (= (bvxor x8 x8) (_ bv0 8))))))
(let (($x57 (and xi8 (= x8 (_ bv1 8)))))
(and $x57 $x156))))
(check-sat)

; 8:same:or:2
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x8 () (_ BitVec 8))
(declare-fun xi8 () Bool)
(assert
 (let (($x59 (= x8 (_ bv1 8))))
(let (($x57 (and xi8 $x59)))
(and $x57 (not (and xi8 (= (bvor x8 x8) (_ bv1 8))))))))
(check-sat)

; 8:join:3:0
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun xi8 () Bool)
(assert
 (let (($x46 (not true)))
(and (or xi8 true) $x46)))
(check-sat)

; 8:transfer:add:3:0
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun xi8 () Bool)
(assert
 (let (($x46 (not true)))
(and (and xi8 true) $x46)))
(check-sat)

; 8:transfer:sub:3:0
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun xi8 () Bool)
(assert
 (let (($x46 (not true)))
(and (and xi8 true) $x46)))
(check-sat)

; 8:transfer:mul:3:0
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun xi8 () Bool)
(assert
 (let (($x46 (not true)))
(and (and xi8 true) $x46)))
(check-sat)

; 8:transfer:and:3:0
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun xi8 () Bool)
(assert
 (let (($x46 (not true)))
(and (and xi8 true) $x46)))
(check-sat)

; 8:transfer:xor:3:0
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun xi8 () Bool)
(assert
 (let (($x46 (not true)))
(and (and xi8 true) $x46)))
(check-sat)

; 8:transfer:or:3:0
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun xi8 () Bool)
(assert
 (let (($x46 (not true)))
(and (and xi8 true) $x46)))
(check-sat)

; 8:join:3:1
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun xi8 () Bool)
(declare-fun x8 () (_ BitVec 8))
(assert
 (let (($x111 (not xi8)))
(let (($x49 (and xi8 (= x8 (_ bv0 8)))))
(let (($x217 (or xi8 $x49)))
(and $x217 $x111)))))
(check-sat)

; 8:transfer:add:3:1
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun yi8 () Bool)
(declare-fun xi8 () Bool)
(declare-fun y8 () (_ BitVec 8))
(assert
 (let (($x80 (and xi8 yi8)))
(let (($x118 (not $x80)))
(let (($x54 (= y8 (_ bv0 8))))
(let (($x55 (and yi8 $x54)))
(let (($x219 (and xi8 $x55)))
(and $x219 $x118)))))))
(check-sat)

; 8:transfer:sub:3:1
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun yi8 () Bool)
(declare-fun xi8 () Bool)
(declare-fun y8 () (_ BitVec 8))
(assert
 (let (($x80 (and xi8 yi8)))
(let (($x118 (not $x80)))
(let (($x54 (= y8 (_ bv0 8))))
(let (($x55 (and yi8 $x54)))
(let (($x219 (and xi8 $x55)))
(and $x219 $x118)))))))
(check-sat)

; 8:transfer:mul:3:1
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y8 () (_ BitVec 8))
(declare-fun x8 () (_ BitVec 8))
(declare-fun yi8 () Bool)
(declare-fun xi8 () Bool)
(assert
 (let (($x93 (not (and (and xi8 yi8) (= (bvmul x8 y8) (_ bv0 8))))))
(let (($x54 (= y8 (_ bv0 8))))
(let (($x55 (and yi8 $x54)))
(let (($x219 (and xi8 $x55)))
(and $x219 $x93))))))
(check-sat)

; 8:transfer:and:3:1
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y8 () (_ BitVec 8))
(declare-fun x8 () (_ BitVec 8))
(declare-fun yi8 () Bool)
(declare-fun xi8 () Bool)
(assert
 (let (($x98 (not (and (and xi8 yi8) (= (bvand x8 y8) (_ bv0 8))))))
(let (($x54 (= y8 (_ bv0 8))))
(let (($x55 (and yi8 $x54)))
(let (($x219 (and xi8 $x55)))
(and $x219 $x98))))))
(check-sat)

; 8:transfer:xor:3:1
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun yi8 () Bool)
(declare-fun xi8 () Bool)
(declare-fun y8 () (_ BitVec 8))
(assert
 (let (($x80 (and xi8 yi8)))
(let (($x118 (not $x80)))
(let (($x54 (= y8 (_ bv0 8))))
(let (($x55 (and yi8 $x54)))
(let (($x219 (and xi8 $x55)))
(and $x219 $x118)))))))
(check-sat)

; 8:transfer:or:3:1
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun yi8 () Bool)
(declare-fun xi8 () Bool)
(declare-fun y8 () (_ BitVec 8))
(assert
 (let (($x80 (and xi8 yi8)))
(let (($x118 (not $x80)))
(let (($x54 (= y8 (_ bv0 8))))
(let (($x55 (and yi8 $x54)))
(let (($x219 (and xi8 $x55)))
(and $x219 $x118)))))))
(check-sat)

; 8:join:3:2
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun xi8 () Bool)
(declare-fun x8 () (_ BitVec 8))
(assert
 (let (($x111 (not xi8)))
(let (($x57 (and xi8 (= x8 (_ bv1 8)))))
(let (($x223 (or xi8 $x57)))
(and $x223 $x111)))))
(check-sat)

; 8:transfer:add:3:2
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun yi8 () Bool)
(declare-fun xi8 () Bool)
(declare-fun y8 () (_ BitVec 8))
(assert
 (let (($x80 (and xi8 yi8)))
(let (($x118 (not $x80)))
(and (and xi8 (and yi8 (= y8 (_ bv1 8)))) $x118))))
(check-sat)

; 8:transfer:sub:3:2
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun yi8 () Bool)
(declare-fun xi8 () Bool)
(declare-fun y8 () (_ BitVec 8))
(assert
 (let (($x80 (and xi8 yi8)))
(let (($x118 (not $x80)))
(and (and xi8 (and yi8 (= y8 (_ bv1 8)))) $x118))))
(check-sat)

; 8:transfer:mul:3:2
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun yi8 () Bool)
(declare-fun xi8 () Bool)
(declare-fun y8 () (_ BitVec 8))
(assert
 (let (($x80 (and xi8 yi8)))
(let (($x118 (not $x80)))
(and (and xi8 (and yi8 (= y8 (_ bv1 8)))) $x118))))
(check-sat)

; 8:transfer:and:3:2
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun yi8 () Bool)
(declare-fun xi8 () Bool)
(declare-fun y8 () (_ BitVec 8))
(assert
 (let (($x80 (and xi8 yi8)))
(let (($x118 (not $x80)))
(and (and xi8 (and yi8 (= y8 (_ bv1 8)))) $x118))))
(check-sat)

; 8:transfer:xor:3:2
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun yi8 () Bool)
(declare-fun xi8 () Bool)
(declare-fun y8 () (_ BitVec 8))
(assert
 (let (($x80 (and xi8 yi8)))
(let (($x118 (not $x80)))
(and (and xi8 (and yi8 (= y8 (_ bv1 8)))) $x118))))
(check-sat)

; 8:transfer:or:3:2
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun yi8 () Bool)
(declare-fun xi8 () Bool)
(declare-fun y8 () (_ BitVec 8))
(assert
 (let (($x80 (and xi8 yi8)))
(let (($x118 (not $x80)))
(and (and xi8 (and yi8 (= y8 (_ bv1 8)))) $x118))))
(check-sat)

; 8:join:3:3
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun xi8 () Bool)
(assert
 (let (($x111 (not xi8)))
(and (or xi8 xi8) $x111)))
(check-sat)

; 8:transfer:add:3:3
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun yi8 () Bool)
(declare-fun xi8 () Bool)
(assert
 (let (($x80 (and xi8 yi8)))
(let (($x118 (not $x80)))
(and $x80 $x118))))
(check-sat)

; 8:transfer:sub:3:3
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun yi8 () Bool)
(declare-fun xi8 () Bool)
(assert
 (let (($x80 (and xi8 yi8)))
(let (($x118 (not $x80)))
(and $x80 $x118))))
(check-sat)

; 8:transfer:mul:3:3
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun yi8 () Bool)
(declare-fun xi8 () Bool)
(assert
 (let (($x80 (and xi8 yi8)))
(let (($x118 (not $x80)))
(and $x80 $x118))))
(check-sat)

; 8:transfer:and:3:3
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun yi8 () Bool)
(declare-fun xi8 () Bool)
(assert
 (let (($x80 (and xi8 yi8)))
(let (($x118 (not $x80)))
(and $x80 $x118))))
(check-sat)

; 8:transfer:xor:3:3
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun yi8 () Bool)
(declare-fun xi8 () Bool)
(assert
 (let (($x80 (and xi8 yi8)))
(let (($x118 (not $x80)))
(and $x80 $x118))))
(check-sat)

; 8:transfer:or:3:3
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun yi8 () Bool)
(declare-fun xi8 () Bool)
(assert
 (let (($x80 (and xi8 yi8)))
(let (($x118 (not $x80)))
(and $x80 $x118))))
(check-sat)

; 8:same:add:3
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun xi8 () Bool)
(assert
 (let (($x111 (not xi8)))
(and xi8 $x111)))
(check-sat)

; 8:same:sub:3
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x8 () (_ BitVec 8))
(declare-fun xi8 () Bool)
(assert
 (let (($x143 (not (and xi8 (= (bvsub x8 x8) (_ bv0 8))))))
(and xi8 $x143)))
(check-sat)

; 8:same:mul:3
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun xi8 () Bool)
(assert
 (let (($x111 (not xi8)))
(and xi8 $x111)))
(check-sat)

; 8:same:and:3
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun xi8 () Bool)
(assert
 (let (($x111 (not xi8)))
(and xi8 $x111)))
(check-sat)

; 8:same:xor:3
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x8 () (_ BitVec 8))
(declare-fun xi8 () Bool)
(assert
 (let (($x156 (not (and xi8 (= (bvxor x8 x8) (_ bv0 8))))))
(and xi8 $x156)))
(check-sat)

; 8:same:or:3
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun xi8 () Bool)
(assert
 (let (($x111 (not xi8)))
(and xi8 $x111)))
(check-sat)

; 16:identity:add_zero
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x16 () (_ BitVec 16))
(assert
 (and (distinct (bvadd x16 (_ bv0 16)) x16) true))
(check-sat)

; 16:identity:zero_add
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x16 () (_ BitVec 16))
(assert
 (and (distinct (bvadd (_ bv0 16) x16) x16) true))
(check-sat)

; 16:identity:sub_zero
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x16 () (_ BitVec 16))
(assert
 (and (distinct (bvsub x16 (_ bv0 16)) x16) true))
(check-sat)

; 16:identity:mul_one
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x16 () (_ BitVec 16))
(assert
 (and (distinct (bvmul x16 (_ bv1 16)) x16) true))
(check-sat)

; 16:identity:one_mul
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x16 () (_ BitVec 16))
(assert
 (and (distinct (bvmul (_ bv1 16) x16) x16) true))
(check-sat)

; 16:identity:mul_zero
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x16 () (_ BitVec 16))
(assert
 (and (distinct (_ bv0 16) (bvmul x16 (_ bv0 16))) true))
(check-sat)

; 16:identity:zero_mul
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x16 () (_ BitVec 16))
(assert
 (and (distinct (_ bv0 16) (bvmul (_ bv0 16) x16)) true))
(check-sat)

; 16:identity:and_zero
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x16 () (_ BitVec 16))
(assert
 (and (distinct (_ bv0 16) (bvand x16 (_ bv0 16))) true))
(check-sat)

; 16:identity:zero_and
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x16 () (_ BitVec 16))
(assert
 (and (distinct (_ bv0 16) (bvand (_ bv0 16) x16)) true))
(check-sat)

; 16:identity:xor_zero
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x16 () (_ BitVec 16))
(assert
 (and (distinct (bvxor x16 (_ bv0 16)) x16) true))
(check-sat)

; 16:identity:zero_xor
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x16 () (_ BitVec 16))
(assert
 (and (distinct (bvxor (_ bv0 16) x16) x16) true))
(check-sat)

; 16:identity:or_zero
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x16 () (_ BitVec 16))
(assert
 (and (distinct (bvor x16 (_ bv0 16)) x16) true))
(check-sat)

; 16:identity:zero_or
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x16 () (_ BitVec 16))
(assert
 (and (distinct (bvor (_ bv0 16) x16) x16) true))
(check-sat)

; 16:identity:self_sub
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x16 () (_ BitVec 16))
(assert
 (let ((?x252 (bvsub x16 x16)))
(and (distinct (_ bv0 16) ?x252) true)))
(check-sat)

; 16:identity:self_xor
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x16 () (_ BitVec 16))
(assert
 (let ((?x253 (bvxor x16 x16)))
(and (distinct (_ bv0 16) ?x253) true)))
(check-sat)

; 16:identity:self_and
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x16 () (_ BitVec 16))
(assert
 (let ((?x254 (bvand x16 x16)))
(and (distinct ?x254 x16) true)))
(check-sat)

; 16:identity:self_or
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x16 () (_ BitVec 16))
(assert
 (let ((?x255 (bvor x16 x16)))
(and (distinct ?x255 x16) true)))
(check-sat)

; 16:join:0:0
(reset)
; benchmark generated from python API
(set-info :status unknown)
(assert
 (let (($x46 (not true)))
(and (or true true) $x46)))
(check-sat)

; 16:transfer:add:0:0
(reset)
; benchmark generated from python API
(set-info :status unknown)
(assert
 (let (($x46 (not true)))
(and (and true true) $x46)))
(check-sat)

; 16:transfer:sub:0:0
(reset)
; benchmark generated from python API
(set-info :status unknown)
(assert
 (let (($x46 (not true)))
(and (and true true) $x46)))
(check-sat)

; 16:transfer:mul:0:0
(reset)
; benchmark generated from python API
(set-info :status unknown)
(assert
 (let (($x46 (not true)))
(and (and true true) $x46)))
(check-sat)

; 16:transfer:and:0:0
(reset)
; benchmark generated from python API
(set-info :status unknown)
(assert
 (let (($x46 (not true)))
(and (and true true) $x46)))
(check-sat)

; 16:transfer:xor:0:0
(reset)
; benchmark generated from python API
(set-info :status unknown)
(assert
 (let (($x46 (not true)))
(and (and true true) $x46)))
(check-sat)

; 16:transfer:or:0:0
(reset)
; benchmark generated from python API
(set-info :status unknown)
(assert
 (let (($x46 (not true)))
(and (and true true) $x46)))
(check-sat)

; 16:join:0:1
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x16 () (_ BitVec 16))
(declare-fun xi16 () Bool)
(assert
 (let (($x46 (not true)))
(and (or true (and xi16 (= x16 (_ bv0 16)))) $x46)))
(check-sat)

; 16:transfer:add:0:1
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y16 () (_ BitVec 16))
(declare-fun yi16 () Bool)
(assert
 (let (($x46 (not true)))
(and (and true (and yi16 (= y16 (_ bv0 16)))) $x46)))
(check-sat)

; 16:transfer:sub:0:1
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y16 () (_ BitVec 16))
(declare-fun yi16 () Bool)
(assert
 (let (($x46 (not true)))
(and (and true (and yi16 (= y16 (_ bv0 16)))) $x46)))
(check-sat)

; 16:transfer:mul:0:1
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y16 () (_ BitVec 16))
(declare-fun yi16 () Bool)
(assert
 (let (($x46 (not true)))
(and (and true (and yi16 (= y16 (_ bv0 16)))) $x46)))
(check-sat)

; 16:transfer:and:0:1
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y16 () (_ BitVec 16))
(declare-fun yi16 () Bool)
(assert
 (let (($x46 (not true)))
(and (and true (and yi16 (= y16 (_ bv0 16)))) $x46)))
(check-sat)

; 16:transfer:xor:0:1
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y16 () (_ BitVec 16))
(declare-fun yi16 () Bool)
(assert
 (let (($x46 (not true)))
(and (and true (and yi16 (= y16 (_ bv0 16)))) $x46)))
(check-sat)

; 16:transfer:or:0:1
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y16 () (_ BitVec 16))
(declare-fun yi16 () Bool)
(assert
 (let (($x46 (not true)))
(and (and true (and yi16 (= y16 (_ bv0 16)))) $x46)))
(check-sat)

; 16:join:0:2
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x16 () (_ BitVec 16))
(declare-fun xi16 () Bool)
(assert
 (let (($x46 (not true)))
(and (or true (and xi16 (= x16 (_ bv1 16)))) $x46)))
(check-sat)

; 16:transfer:add:0:2
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y16 () (_ BitVec 16))
(declare-fun yi16 () Bool)
(assert
 (let (($x46 (not true)))
(and (and true (and yi16 (= y16 (_ bv1 16)))) $x46)))
(check-sat)

; 16:transfer:sub:0:2
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y16 () (_ BitVec 16))
(declare-fun yi16 () Bool)
(assert
 (let (($x46 (not true)))
(and (and true (and yi16 (= y16 (_ bv1 16)))) $x46)))
(check-sat)

; 16:transfer:mul:0:2
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y16 () (_ BitVec 16))
(declare-fun yi16 () Bool)
(assert
 (let (($x46 (not true)))
(and (and true (and yi16 (= y16 (_ bv1 16)))) $x46)))
(check-sat)

; 16:transfer:and:0:2
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y16 () (_ BitVec 16))
(declare-fun yi16 () Bool)
(assert
 (let (($x46 (not true)))
(and (and true (and yi16 (= y16 (_ bv1 16)))) $x46)))
(check-sat)

; 16:transfer:xor:0:2
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y16 () (_ BitVec 16))
(declare-fun yi16 () Bool)
(assert
 (let (($x46 (not true)))
(and (and true (and yi16 (= y16 (_ bv1 16)))) $x46)))
(check-sat)

; 16:transfer:or:0:2
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y16 () (_ BitVec 16))
(declare-fun yi16 () Bool)
(assert
 (let (($x46 (not true)))
(and (and true (and yi16 (= y16 (_ bv1 16)))) $x46)))
(check-sat)

; 16:join:0:3
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun xi16 () Bool)
(assert
 (let (($x46 (not true)))
(and (or true xi16) $x46)))
(check-sat)

; 16:transfer:add:0:3
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun yi16 () Bool)
(assert
 (let (($x46 (not true)))
(and (and true yi16) $x46)))
(check-sat)

; 16:transfer:sub:0:3
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun yi16 () Bool)
(assert
 (let (($x46 (not true)))
(and (and true yi16) $x46)))
(check-sat)

; 16:transfer:mul:0:3
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun yi16 () Bool)
(assert
 (let (($x46 (not true)))
(and (and true yi16) $x46)))
(check-sat)

; 16:transfer:and:0:3
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun yi16 () Bool)
(assert
 (let (($x46 (not true)))
(and (and true yi16) $x46)))
(check-sat)

; 16:transfer:xor:0:3
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun yi16 () Bool)
(assert
 (let (($x46 (not true)))
(and (and true yi16) $x46)))
(check-sat)

; 16:transfer:or:0:3
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun yi16 () Bool)
(assert
 (let (($x46 (not true)))
(and (and true yi16) $x46)))
(check-sat)

; 16:same:add:0
(reset)
; benchmark generated from python API
(set-info :status unknown)
(assert
 (let (($x46 (not true)))
(and true $x46)))
(check-sat)

; 16:same:sub:0
(reset)
; benchmark generated from python API
(set-info :status unknown)
(assert
 (let (($x46 (not true)))
(and true $x46)))
(check-sat)

; 16:same:mul:0
(reset)
; benchmark generated from python API
(set-info :status unknown)
(assert
 (let (($x46 (not true)))
(and true $x46)))
(check-sat)

; 16:same:and:0
(reset)
; benchmark generated from python API
(set-info :status unknown)
(assert
 (let (($x46 (not true)))
(and true $x46)))
(check-sat)

; 16:same:xor:0
(reset)
; benchmark generated from python API
(set-info :status unknown)
(assert
 (let (($x46 (not true)))
(and true $x46)))
(check-sat)

; 16:same:or:0
(reset)
; benchmark generated from python API
(set-info :status unknown)
(assert
 (let (($x46 (not true)))
(and true $x46)))
(check-sat)

; 16:join:1:0
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x16 () (_ BitVec 16))
(declare-fun xi16 () Bool)
(assert
 (let (($x46 (not true)))
(and (or (and xi16 (= x16 (_ bv0 16))) true) $x46)))
(check-sat)

; 16:transfer:add:1:0
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x16 () (_ BitVec 16))
(declare-fun xi16 () Bool)
(assert
 (let (($x46 (not true)))
(and (and (and xi16 (= x16 (_ bv0 16))) true) $x46)))
(check-sat)

; 16:transfer:sub:1:0
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x16 () (_ BitVec 16))
(declare-fun xi16 () Bool)
(assert
 (let (($x46 (not true)))
(and (and (and xi16 (= x16 (_ bv0 16))) true) $x46)))
(check-sat)

; 16:transfer:mul:1:0
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x16 () (_ BitVec 16))
(declare-fun xi16 () Bool)
(assert
 (let (($x46 (not true)))
(and (and (and xi16 (= x16 (_ bv0 16))) true) $x46)))
(check-sat)

; 16:transfer:and:1:0
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x16 () (_ BitVec 16))
(declare-fun xi16 () Bool)
(assert
 (let (($x46 (not true)))
(and (and (and xi16 (= x16 (_ bv0 16))) true) $x46)))
(check-sat)

; 16:transfer:xor:1:0
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x16 () (_ BitVec 16))
(declare-fun xi16 () Bool)
(assert
 (let (($x46 (not true)))
(and (and (and xi16 (= x16 (_ bv0 16))) true) $x46)))
(check-sat)

; 16:transfer:or:1:0
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x16 () (_ BitVec 16))
(declare-fun xi16 () Bool)
(assert
 (let (($x46 (not true)))
(and (and (and xi16 (= x16 (_ bv0 16))) true) $x46)))
(check-sat)

; 16:join:1:1
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x16 () (_ BitVec 16))
(declare-fun xi16 () Bool)
(assert
 (let (($x273 (= x16 (_ bv0 16))))
(let (($x274 (and xi16 $x273)))
(let (($x296 (not $x274)))
(and (or $x274 $x274) $x296)))))
(check-sat)

; 16:transfer:add:1:1
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y16 () (_ BitVec 16))
(declare-fun x16 () (_ BitVec 16))
(declare-fun yi16 () Bool)
(declare-fun xi16 () Bool)
(assert
 (let (($x277 (= y16 (_ bv0 16))))
(let (($x278 (and yi16 $x277)))
(let (($x273 (= x16 (_ bv0 16))))
(let (($x274 (and xi16 $x273)))
(let (($x300 (and $x274 $x278)))
(and $x300 (not (and (and xi16 yi16) (= (bvadd x16 y16) (_ bv0 16)))))))))))
(check-sat)

; 16:transfer:sub:1:1
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y16 () (_ BitVec 16))
(declare-fun x16 () (_ BitVec 16))
(declare-fun yi16 () Bool)
(declare-fun xi16 () Bool)
(assert
 (let (($x310 (not (and (and xi16 yi16) (= (bvsub x16 y16) (_ bv0 16))))))
(let (($x277 (= y16 (_ bv0 16))))
(let (($x278 (and yi16 $x277)))
(let (($x273 (= x16 (_ bv0 16))))
(let (($x274 (and xi16 $x273)))
(let (($x300 (and $x274 $x278)))
(and $x300 $x310))))))))
(check-sat)

; 16:transfer:mul:1:1
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y16 () (_ BitVec 16))
(declare-fun x16 () (_ BitVec 16))
(declare-fun yi16 () Bool)
(declare-fun xi16 () Bool)
(assert
 (let (($x315 (not (and (and xi16 yi16) (= (bvmul x16 y16) (_ bv0 16))))))
(let (($x277 (= y16 (_ bv0 16))))
(let (($x278 (and yi16 $x277)))
(let (($x273 (= x16 (_ bv0 16))))
(let (($x274 (and xi16 $x273)))
(let (($x300 (and $x274 $x278)))
(and $x300 $x315))))))))
(check-sat)

; 16:transfer:and:1:1
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y16 () (_ BitVec 16))
(declare-fun x16 () (_ BitVec 16))
(declare-fun yi16 () Bool)
(declare-fun xi16 () Bool)
(assert
 (let (($x320 (not (and (and xi16 yi16) (= (bvand x16 y16) (_ bv0 16))))))
(let (($x277 (= y16 (_ bv0 16))))
(let (($x278 (and yi16 $x277)))
(let (($x273 (= x16 (_ bv0 16))))
(let (($x274 (and xi16 $x273)))
(let (($x300 (and $x274 $x278)))
(and $x300 $x320))))))))
(check-sat)

; 16:transfer:xor:1:1
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y16 () (_ BitVec 16))
(declare-fun x16 () (_ BitVec 16))
(declare-fun yi16 () Bool)
(declare-fun xi16 () Bool)
(assert
 (let (($x325 (not (and (and xi16 yi16) (= (bvxor x16 y16) (_ bv0 16))))))
(let (($x277 (= y16 (_ bv0 16))))
(let (($x278 (and yi16 $x277)))
(let (($x273 (= x16 (_ bv0 16))))
(let (($x274 (and xi16 $x273)))
(let (($x300 (and $x274 $x278)))
(and $x300 $x325))))))))
(check-sat)

; 16:transfer:or:1:1
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y16 () (_ BitVec 16))
(declare-fun x16 () (_ BitVec 16))
(declare-fun yi16 () Bool)
(declare-fun xi16 () Bool)
(assert
 (let (($x277 (= y16 (_ bv0 16))))
(let (($x278 (and yi16 $x277)))
(let (($x273 (= x16 (_ bv0 16))))
(let (($x274 (and xi16 $x273)))
(let (($x300 (and $x274 $x278)))
(and $x300 (not (and (and xi16 yi16) (= (bvor x16 y16) (_ bv0 16)))))))))))
(check-sat)

; 16:join:1:2
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun xi16 () Bool)
(declare-fun x16 () (_ BitVec 16))
(assert
 (let (($x333 (not xi16)))
(let (($x280 (and xi16 (= x16 (_ bv1 16)))))
(let (($x274 (and xi16 (= x16 (_ bv0 16)))))
(let (($x332 (or $x274 $x280)))
(and $x332 $x333))))))
(check-sat)

; 16:transfer:add:1:2
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y16 () (_ BitVec 16))
(declare-fun x16 () (_ BitVec 16))
(declare-fun yi16 () Bool)
(declare-fun xi16 () Bool)
(assert
 (let (($x338 (not (and (and xi16 yi16) (= (bvadd x16 y16) (_ bv1 16))))))
(let (($x285 (= y16 (_ bv1 16))))
(let (($x286 (and yi16 $x285)))
(let (($x273 (= x16 (_ bv0 16))))
(let (($x274 (and xi16 $x273)))
(let (($x335 (and $x274 $x286)))
(and $x335 $x338))))))))
(check-sat)

; 16:transfer:sub:1:2
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun yi16 () Bool)
(declare-fun xi16 () Bool)
(declare-fun y16 () (_ BitVec 16))
(declare-fun x16 () (_ BitVec 16))
(assert
 (let (($x302 (and xi16 yi16)))
(let (($x340 (not $x302)))
(let (($x285 (= y16 (_ bv1 16))))
(let (($x286 (and yi16 $x285)))
(let (($x273 (= x16 (_ bv0 16))))
(let (($x274 (and xi16 $x273)))
(let (($x335 (and $x274 $x286)))
(and $x335 $x340)))))))))
(check-sat)

; 16:transfer:mul:1:2
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y16 () (_ BitVec 16))
(declare-fun x16 () (_ BitVec 16))
(declare-fun yi16 () Bool)
(declare-fun xi16 () Bool)
(assert
 (let (($x315 (not (and (and xi16 yi16) (= (bvmul x16 y16) (_ bv0 16))))))
(let (($x285 (= y16 (_ bv1 16))))
(let (($x286 (and yi16 $x285)))
(let (($x273 (= x16 (_ bv0 16))))
(let (($x274 (and xi16 $x273)))
(let (($x335 (and $x274 $x286)))
(and $x335 $x315))))))))
(check-sat)

; 16:transfer:and:1:2
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y16 () (_ BitVec 16))
(declare-fun x16 () (_ BitVec 16))
(declare-fun yi16 () Bool)
(declare-fun xi16 () Bool)
(assert
 (let (($x320 (not (and (and xi16 yi16) (= (bvand x16 y16) (_ bv0 16))))))
(let (($x285 (= y16 (_ bv1 16))))
(let (($x286 (and yi16 $x285)))
(let (($x273 (= x16 (_ bv0 16))))
(let (($x274 (and xi16 $x273)))
(let (($x335 (and $x274 $x286)))
(and $x335 $x320))))))))
(check-sat)

; 16:transfer:xor:1:2
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y16 () (_ BitVec 16))
(declare-fun x16 () (_ BitVec 16))
(declare-fun yi16 () Bool)
(declare-fun xi16 () Bool)
(assert
 (let (($x346 (not (and (and xi16 yi16) (= (bvxor x16 y16) (_ bv1 16))))))
(let (($x285 (= y16 (_ bv1 16))))
(let (($x286 (and yi16 $x285)))
(let (($x273 (= x16 (_ bv0 16))))
(let (($x274 (and xi16 $x273)))
(let (($x335 (and $x274 $x286)))
(and $x335 $x346))))))))
(check-sat)

; 16:transfer:or:1:2
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y16 () (_ BitVec 16))
(declare-fun x16 () (_ BitVec 16))
(declare-fun yi16 () Bool)
(declare-fun xi16 () Bool)
(assert
 (let (($x350 (not (and (and xi16 yi16) (= (bvor x16 y16) (_ bv1 16))))))
(let (($x285 (= y16 (_ bv1 16))))
(let (($x286 (and yi16 $x285)))
(let (($x273 (= x16 (_ bv0 16))))
(let (($x274 (and xi16 $x273)))
(let (($x335 (and $x274 $x286)))
(and $x335 $x350))))))))
(check-sat)

; 16:join:1:3
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun xi16 () Bool)
(declare-fun x16 () (_ BitVec 16))
(assert
 (let (($x333 (not xi16)))
(and (or (and xi16 (= x16 (_ bv0 16))) xi16) $x333)))
(check-sat)

; 16:transfer:add:1:3
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun yi16 () Bool)
(declare-fun xi16 () Bool)
(declare-fun x16 () (_ BitVec 16))
(assert
 (let (($x302 (and xi16 yi16)))
(let (($x340 (not $x302)))
(let (($x273 (= x16 (_ bv0 16))))
(let (($x274 (and xi16 $x273)))
(let (($x354 (and $x274 yi16)))
(and $x354 $x340)))))))
(check-sat)

; 16:transfer:sub:1:3
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun yi16 () Bool)
(declare-fun xi16 () Bool)
(declare-fun x16 () (_ BitVec 16))
(assert
 (let (($x302 (and xi16 yi16)))
(let (($x340 (not $x302)))
(let (($x273 (= x16 (_ bv0 16))))
(let (($x274 (and xi16 $x273)))
(let (($x354 (and $x274 yi16)))
(and $x354 $x340)))))))
(check-sat)

; 16:transfer:mul:1:3
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y16 () (_ BitVec 16))
(declare-fun x16 () (_ BitVec 16))
(declare-fun yi16 () Bool)
(declare-fun xi16 () Bool)
(assert
 (let (($x315 (not (and (and xi16 yi16) (= (bvmul x16 y16) (_ bv0 16))))))
(let (($x273 (= x16 (_ bv0 16))))
(let (($x274 (and xi16 $x273)))
(let (($x354 (and $x274 yi16)))
(and $x354 $x315))))))
(check-sat)

; 16:transfer:and:1:3
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y16 () (_ BitVec 16))
(declare-fun x16 () (_ BitVec 16))
(declare-fun yi16 () Bool)
(declare-fun xi16 () Bool)
(assert
 (let (($x320 (not (and (and xi16 yi16) (= (bvand x16 y16) (_ bv0 16))))))
(let (($x273 (= x16 (_ bv0 16))))
(let (($x274 (and xi16 $x273)))
(let (($x354 (and $x274 yi16)))
(and $x354 $x320))))))
(check-sat)

; 16:transfer:xor:1:3
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun yi16 () Bool)
(declare-fun xi16 () Bool)
(declare-fun x16 () (_ BitVec 16))
(assert
 (let (($x302 (and xi16 yi16)))
(let (($x340 (not $x302)))
(let (($x273 (= x16 (_ bv0 16))))
(let (($x274 (and xi16 $x273)))
(let (($x354 (and $x274 yi16)))
(and $x354 $x340)))))))
(check-sat)

; 16:transfer:or:1:3
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun yi16 () Bool)
(declare-fun xi16 () Bool)
(declare-fun x16 () (_ BitVec 16))
(assert
 (let (($x302 (and xi16 yi16)))
(let (($x340 (not $x302)))
(let (($x273 (= x16 (_ bv0 16))))
(let (($x274 (and xi16 $x273)))
(let (($x354 (and $x274 yi16)))
(and $x354 $x340)))))))
(check-sat)

; 16:same:add:1
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x16 () (_ BitVec 16))
(declare-fun xi16 () Bool)
(assert
 (let (($x273 (= x16 (_ bv0 16))))
(let (($x274 (and xi16 $x273)))
(and $x274 (not (and xi16 (= (bvadd x16 x16) (_ bv0 16))))))))
(check-sat)

; 16:same:sub:1
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x16 () (_ BitVec 16))
(declare-fun xi16 () Bool)
(assert
 (let (($x365 (not (and xi16 (= (bvsub x16 x16) (_ bv0 16))))))
(let (($x274 (and xi16 (= x16 (_ bv0 16)))))
(and $x274 $x365))))
(check-sat)

; 16:same:mul:1
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x16 () (_ BitVec 16))
(declare-fun xi16 () Bool)
(assert
 (let (($x370 (not (and xi16 (= (bvmul x16 x16) (_ bv0 16))))))
(let (($x273 (= x16 (_ bv0 16))))
(let (($x274 (and xi16 $x273)))
(and $x274 $x370)))))
(check-sat)

; 16:same:and:1
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x16 () (_ BitVec 16))
(declare-fun xi16 () Bool)
(assert
 (let (($x273 (= x16 (_ bv0 16))))
(let (($x274 (and xi16 $x273)))
(and $x274 (not (and xi16 (= (bvand x16 x16) (_ bv0 16))))))))
(check-sat)

; 16:same:xor:1
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x16 () (_ BitVec 16))
(declare-fun xi16 () Bool)
(assert
 (let (($x378 (not (and xi16 (= (bvxor x16 x16) (_ bv0 16))))))
(let (($x274 (and xi16 (= x16 (_ bv0 16)))))
(and $x274 $x378))))
(check-sat)

; 16:same:or:1
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x16 () (_ BitVec 16))
(declare-fun xi16 () Bool)
(assert
 (let (($x273 (= x16 (_ bv0 16))))
(let (($x274 (and xi16 $x273)))
(and $x274 (not (and xi16 (= (bvor x16 x16) (_ bv0 16))))))))
(check-sat)

; 16:join:2:0
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x16 () (_ BitVec 16))
(declare-fun xi16 () Bool)
(assert
 (let (($x46 (not true)))
(and (or (and xi16 (= x16 (_ bv1 16))) true) $x46)))
(check-sat)

; 16:transfer:add:2:0
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x16 () (_ BitVec 16))
(declare-fun xi16 () Bool)
(assert
 (let (($x46 (not true)))
(and (and (and xi16 (= x16 (_ bv1 16))) true) $x46)))
(check-sat)

; 16:transfer:sub:2:0
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x16 () (_ BitVec 16))
(declare-fun xi16 () Bool)
(assert
 (let (($x46 (not true)))
(and (and (and xi16 (= x16 (_ bv1 16))) true) $x46)))
(check-sat)

; 16:transfer:mul:2:0
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x16 () (_ BitVec 16))
(declare-fun xi16 () Bool)
(assert
 (let (($x46 (not true)))
(and (and (and xi16 (= x16 (_ bv1 16))) true) $x46)))
(check-sat)

; 16:transfer:and:2:0
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x16 () (_ BitVec 16))
(declare-fun xi16 () Bool)
(assert
 (let (($x46 (not true)))
(and (and (and xi16 (= x16 (_ bv1 16))) true) $x46)))
(check-sat)

; 16:transfer:xor:2:0
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x16 () (_ BitVec 16))
(declare-fun xi16 () Bool)
(assert
 (let (($x46 (not true)))
(and (and (and xi16 (= x16 (_ bv1 16))) true) $x46)))
(check-sat)

; 16:transfer:or:2:0
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x16 () (_ BitVec 16))
(declare-fun xi16 () Bool)
(assert
 (let (($x46 (not true)))
(and (and (and xi16 (= x16 (_ bv1 16))) true) $x46)))
(check-sat)

; 16:join:2:1
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun xi16 () Bool)
(declare-fun x16 () (_ BitVec 16))
(assert
 (let (($x333 (not xi16)))
(and (or (and xi16 (= x16 (_ bv1 16))) (and xi16 (= x16 (_ bv0 16)))) $x333)))
(check-sat)

; 16:transfer:add:2:1
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y16 () (_ BitVec 16))
(declare-fun x16 () (_ BitVec 16))
(declare-fun yi16 () Bool)
(declare-fun xi16 () Bool)
(assert
 (let (($x338 (not (and (and xi16 yi16) (= (bvadd x16 y16) (_ bv1 16))))))
(let (($x277 (= y16 (_ bv0 16))))
(let (($x278 (and yi16 $x277)))
(let (($x282 (= x16 (_ bv1 16))))
(let (($x280 (and xi16 $x282)))
(let (($x390 (and $x280 $x278)))
(and $x390 $x338))))))))
(check-sat)

; 16:transfer:sub:2:1
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y16 () (_ BitVec 16))
(declare-fun x16 () (_ BitVec 16))
(declare-fun yi16 () Bool)
(declare-fun xi16 () Bool)
(assert
 (let (($x277 (= y16 (_ bv0 16))))
(let (($x278 (and yi16 $x277)))
(let (($x282 (= x16 (_ bv1 16))))
(let (($x280 (and xi16 $x282)))
(let (($x390 (and $x280 $x278)))
(and $x390 (not (and (and xi16 yi16) (= (bvsub x16 y16) (_ bv1 16)))))))))))
(check-sat)

; 16:transfer:mul:2:1
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y16 () (_ BitVec 16))
(declare-fun x16 () (_ BitVec 16))
(declare-fun yi16 () Bool)
(declare-fun xi16 () Bool)
(assert
 (let (($x315 (not (and (and xi16 yi16) (= (bvmul x16 y16) (_ bv0 16))))))
(let (($x277 (= y16 (_ bv0 16))))
(let (($x278 (and yi16 $x277)))
(let (($x282 (= x16 (_ bv1 16))))
(let (($x280 (and xi16 $x282)))
(let (($x390 (and $x280 $x278)))
(and $x390 $x315))))))))
(check-sat)

; 16:transfer:and:2:1
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y16 () (_ BitVec 16))
(declare-fun x16 () (_ BitVec 16))
(declare-fun yi16 () Bool)
(declare-fun xi16 () Bool)
(assert
 (let (($x320 (not (and (and xi16 yi16) (= (bvand x16 y16) (_ bv0 16))))))
(let (($x277 (= y16 (_ bv0 16))))
(let (($x278 (and yi16 $x277)))
(let (($x282 (= x16 (_ bv1 16))))
(let (($x280 (and xi16 $x282)))
(let (($x390 (and $x280 $x278)))
(and $x390 $x320))))))))
(check-sat)

; 16:transfer:xor:2:1
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y16 () (_ BitVec 16))
(declare-fun x16 () (_ BitVec 16))
(declare-fun yi16 () Bool)
(declare-fun xi16 () Bool)
(assert
 (let (($x346 (not (and (and xi16 yi16) (= (bvxor x16 y16) (_ bv1 16))))))
(let (($x277 (= y16 (_ bv0 16))))
(let (($x278 (and yi16 $x277)))
(let (($x282 (= x16 (_ bv1 16))))
(let (($x280 (and xi16 $x282)))
(let (($x390 (and $x280 $x278)))
(and $x390 $x346))))))))
(check-sat)

; 16:transfer:or:2:1
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y16 () (_ BitVec 16))
(declare-fun x16 () (_ BitVec 16))
(declare-fun yi16 () Bool)
(declare-fun xi16 () Bool)
(assert
 (let (($x350 (not (and (and xi16 yi16) (= (bvor x16 y16) (_ bv1 16))))))
(let (($x277 (= y16 (_ bv0 16))))
(let (($x278 (and yi16 $x277)))
(let (($x282 (= x16 (_ bv1 16))))
(let (($x280 (and xi16 $x282)))
(let (($x390 (and $x280 $x278)))
(and $x390 $x350))))))))
(check-sat)

; 16:join:2:2
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x16 () (_ BitVec 16))
(declare-fun xi16 () Bool)
(assert
 (let (($x282 (= x16 (_ bv1 16))))
(let (($x280 (and xi16 $x282)))
(let (($x401 (not $x280)))
(and (or $x280 $x280) $x401)))))
(check-sat)

; 16:transfer:add:2:2
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun yi16 () Bool)
(declare-fun xi16 () Bool)
(declare-fun y16 () (_ BitVec 16))
(declare-fun x16 () (_ BitVec 16))
(assert
 (let (($x302 (and xi16 yi16)))
(let (($x340 (not $x302)))
(let (($x285 (= y16 (_ bv1 16))))
(let (($x286 (and yi16 $x285)))
(let (($x282 (= x16 (_ bv1 16))))
(let (($x280 (and xi16 $x282)))
(let (($x403 (and $x280 $x286)))
(and $x403 $x340)))))))))
(check-sat)

; 16:transfer:sub:2:2
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y16 () (_ BitVec 16))
(declare-fun x16 () (_ BitVec 16))
(declare-fun yi16 () Bool)
(declare-fun xi16 () Bool)
(assert
 (let (($x310 (not (and (and xi16 yi16) (= (bvsub x16 y16) (_ bv0 16))))))
(let (($x285 (= y16 (_ bv1 16))))
(let (($x286 (and yi16 $x285)))
(let (($x282 (= x16 (_ bv1 16))))
(let (($x280 (and xi16 $x282)))
(let (($x403 (and $x280 $x286)))
(and $x403 $x310))))))))
(check-sat)

; 16:transfer:mul:2:2
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y16 () (_ BitVec 16))
(declare-fun x16 () (_ BitVec 16))
(declare-fun yi16 () Bool)
(declare-fun xi16 () Bool)
(assert
 (let (($x285 (= y16 (_ bv1 16))))
(let (($x286 (and yi16 $x285)))
(let (($x282 (= x16 (_ bv1 16))))
(let (($x280 (and xi16 $x282)))
(let (($x403 (and $x280 $x286)))
(and $x403 (not (and (and xi16 yi16) (= (bvmul x16 y16) (_ bv1 16)))))))))))
(check-sat)

; 16:transfer:and:2:2
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y16 () (_ BitVec 16))
(declare-fun x16 () (_ BitVec 16))
(declare-fun yi16 () Bool)
(declare-fun xi16 () Bool)
(assert
 (let (($x285 (= y16 (_ bv1 16))))
(let (($x286 (and yi16 $x285)))
(let (($x282 (= x16 (_ bv1 16))))
(let (($x280 (and xi16 $x282)))
(let (($x403 (and $x280 $x286)))
(and $x403 (not (and (and xi16 yi16) (= (bvand x16 y16) (_ bv1 16)))))))))))
(check-sat)

; 16:transfer:xor:2:2
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y16 () (_ BitVec 16))
(declare-fun x16 () (_ BitVec 16))
(declare-fun yi16 () Bool)
(declare-fun xi16 () Bool)
(assert
 (let (($x325 (not (and (and xi16 yi16) (= (bvxor x16 y16) (_ bv0 16))))))
(let (($x285 (= y16 (_ bv1 16))))
(let (($x286 (and yi16 $x285)))
(let (($x282 (= x16 (_ bv1 16))))
(let (($x280 (and xi16 $x282)))
(let (($x403 (and $x280 $x286)))
(and $x403 $x325))))))))
(check-sat)

; 16:transfer:or:2:2
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y16 () (_ BitVec 16))
(declare-fun x16 () (_ BitVec 16))
(declare-fun yi16 () Bool)
(declare-fun xi16 () Bool)
(assert
 (let (($x350 (not (and (and xi16 yi16) (= (bvor x16 y16) (_ bv1 16))))))
(let (($x285 (= y16 (_ bv1 16))))
(let (($x286 (and yi16 $x285)))
(let (($x282 (= x16 (_ bv1 16))))
(let (($x280 (and xi16 $x282)))
(let (($x403 (and $x280 $x286)))
(and $x403 $x350))))))))
(check-sat)

; 16:join:2:3
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun xi16 () Bool)
(declare-fun x16 () (_ BitVec 16))
(assert
 (let (($x333 (not xi16)))
(and (or (and xi16 (= x16 (_ bv1 16))) xi16) $x333)))
(check-sat)

; 16:transfer:add:2:3
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun yi16 () Bool)
(declare-fun xi16 () Bool)
(declare-fun x16 () (_ BitVec 16))
(assert
 (let (($x302 (and xi16 yi16)))
(let (($x340 (not $x302)))
(and (and (and xi16 (= x16 (_ bv1 16))) yi16) $x340))))
(check-sat)

; 16:transfer:sub:2:3
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun yi16 () Bool)
(declare-fun xi16 () Bool)
(declare-fun x16 () (_ BitVec 16))
(assert
 (let (($x302 (and xi16 yi16)))
(let (($x340 (not $x302)))
(and (and (and xi16 (= x16 (_ bv1 16))) yi16) $x340))))
(check-sat)

; 16:transfer:mul:2:3
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun yi16 () Bool)
(declare-fun xi16 () Bool)
(declare-fun x16 () (_ BitVec 16))
(assert
 (let (($x302 (and xi16 yi16)))
(let (($x340 (not $x302)))
(and (and (and xi16 (= x16 (_ bv1 16))) yi16) $x340))))
(check-sat)

; 16:transfer:and:2:3
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun yi16 () Bool)
(declare-fun xi16 () Bool)
(declare-fun x16 () (_ BitVec 16))
(assert
 (let (($x302 (and xi16 yi16)))
(let (($x340 (not $x302)))
(and (and (and xi16 (= x16 (_ bv1 16))) yi16) $x340))))
(check-sat)

; 16:transfer:xor:2:3
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun yi16 () Bool)
(declare-fun xi16 () Bool)
(declare-fun x16 () (_ BitVec 16))
(assert
 (let (($x302 (and xi16 yi16)))
(let (($x340 (not $x302)))
(and (and (and xi16 (= x16 (_ bv1 16))) yi16) $x340))))
(check-sat)

; 16:transfer:or:2:3
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun yi16 () Bool)
(declare-fun xi16 () Bool)
(declare-fun x16 () (_ BitVec 16))
(assert
 (let (($x302 (and xi16 yi16)))
(let (($x340 (not $x302)))
(and (and (and xi16 (= x16 (_ bv1 16))) yi16) $x340))))
(check-sat)

; 16:same:add:2
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun xi16 () Bool)
(declare-fun x16 () (_ BitVec 16))
(assert
 (let (($x333 (not xi16)))
(let (($x280 (and xi16 (= x16 (_ bv1 16)))))
(and $x280 $x333))))
(check-sat)

; 16:same:sub:2
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x16 () (_ BitVec 16))
(declare-fun xi16 () Bool)
(assert
 (let (($x365 (not (and xi16 (= (bvsub x16 x16) (_ bv0 16))))))
(let (($x280 (and xi16 (= x16 (_ bv1 16)))))
(and $x280 $x365))))
(check-sat)

; 16:same:mul:2
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x16 () (_ BitVec 16))
(declare-fun xi16 () Bool)
(assert
 (let (($x424 (not (and xi16 (= (bvmul x16 x16) (_ bv1 16))))))
(let (($x282 (= x16 (_ bv1 16))))
(let (($x280 (and xi16 $x282)))
(and $x280 $x424)))))
(check-sat)

; 16:same:and:2
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x16 () (_ BitVec 16))
(declare-fun xi16 () Bool)
(assert
 (let (($x282 (= x16 (_ bv1 16))))
(let (($x280 (and xi16 $x282)))
(and $x280 (not (and xi16 (= (bvand x16 x16) (_ bv1 16))))))))
(check-sat)

; 16:same:xor:2
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x16 () (_ BitVec 16))
(declare-fun xi16 () Bool)
(assert
 (let (($x378 (not (and xi16 (= (bvxor x16 x16) (_ bv0 16))))))
(let (($x280 (and xi16 (= x16 (_ bv1 16)))))
(and $x280 $x378))))
(check-sat)

; 16:same:or:2
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x16 () (_ BitVec 16))
(declare-fun xi16 () Bool)
(assert
 (let (($x282 (= x16 (_ bv1 16))))
(let (($x280 (and xi16 $x282)))
(and $x280 (not (and xi16 (= (bvor x16 x16) (_ bv1 16))))))))
(check-sat)

; 16:join:3:0
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun xi16 () Bool)
(assert
 (let (($x46 (not true)))
(and (or xi16 true) $x46)))
(check-sat)

; 16:transfer:add:3:0
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun xi16 () Bool)
(assert
 (let (($x46 (not true)))
(and (and xi16 true) $x46)))
(check-sat)

; 16:transfer:sub:3:0
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun xi16 () Bool)
(assert
 (let (($x46 (not true)))
(and (and xi16 true) $x46)))
(check-sat)

; 16:transfer:mul:3:0
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun xi16 () Bool)
(assert
 (let (($x46 (not true)))
(and (and xi16 true) $x46)))
(check-sat)

; 16:transfer:and:3:0
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun xi16 () Bool)
(assert
 (let (($x46 (not true)))
(and (and xi16 true) $x46)))
(check-sat)

; 16:transfer:xor:3:0
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun xi16 () Bool)
(assert
 (let (($x46 (not true)))
(and (and xi16 true) $x46)))
(check-sat)

; 16:transfer:or:3:0
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun xi16 () Bool)
(assert
 (let (($x46 (not true)))
(and (and xi16 true) $x46)))
(check-sat)

; 16:join:3:1
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun xi16 () Bool)
(declare-fun x16 () (_ BitVec 16))
(assert
 (let (($x333 (not xi16)))
(let (($x274 (and xi16 (= x16 (_ bv0 16)))))
(let (($x439 (or xi16 $x274)))
(and $x439 $x333)))))
(check-sat)

; 16:transfer:add:3:1
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun yi16 () Bool)
(declare-fun xi16 () Bool)
(declare-fun y16 () (_ BitVec 16))
(assert
 (let (($x302 (and xi16 yi16)))
(let (($x340 (not $x302)))
(let (($x277 (= y16 (_ bv0 16))))
(let (($x278 (and yi16 $x277)))
(let (($x441 (and xi16 $x278)))
(and $x441 $x340)))))))
(check-sat)

; 16:transfer:sub:3:1
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun yi16 () Bool)
(declare-fun xi16 () Bool)
(declare-fun y16 () (_ BitVec 16))
(assert
 (let (($x302 (and xi16 yi16)))
(let (($x340 (not $x302)))
(let (($x277 (= y16 (_ bv0 16))))
(let (($x278 (and yi16 $x277)))
(let (($x441 (and xi16 $x278)))
(and $x441 $x340)))))))
(check-sat)

; 16:transfer:mul:3:1
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y16 () (_ BitVec 16))
(declare-fun x16 () (_ BitVec 16))
(declare-fun yi16 () Bool)
(declare-fun xi16 () Bool)
(assert
 (let (($x315 (not (and (and xi16 yi16) (= (bvmul x16 y16) (_ bv0 16))))))
(let (($x277 (= y16 (_ bv0 16))))
(let (($x278 (and yi16 $x277)))
(let (($x441 (and xi16 $x278)))
(and $x441 $x315))))))
(check-sat)

; 16:transfer:and:3:1
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y16 () (_ BitVec 16))
(declare-fun x16 () (_ BitVec 16))
(declare-fun yi16 () Bool)
(declare-fun xi16 () Bool)
(assert
 (let (($x320 (not (and (and xi16 yi16) (= (bvand x16 y16) (_ bv0 16))))))
(let (($x277 (= y16 (_ bv0 16))))
(let (($x278 (and yi16 $x277)))
(let (($x441 (and xi16 $x278)))
(and $x441 $x320))))))
(check-sat)

; 16:transfer:xor:3:1
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun yi16 () Bool)
(declare-fun xi16 () Bool)
(declare-fun y16 () (_ BitVec 16))
(assert
 (let (($x302 (and xi16 yi16)))
(let (($x340 (not $x302)))
(let (($x277 (= y16 (_ bv0 16))))
(let (($x278 (and yi16 $x277)))
(let (($x441 (and xi16 $x278)))
(and $x441 $x340)))))))
(check-sat)

; 16:transfer:or:3:1
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun yi16 () Bool)
(declare-fun xi16 () Bool)
(declare-fun y16 () (_ BitVec 16))
(assert
 (let (($x302 (and xi16 yi16)))
(let (($x340 (not $x302)))
(let (($x277 (= y16 (_ bv0 16))))
(let (($x278 (and yi16 $x277)))
(let (($x441 (and xi16 $x278)))
(and $x441 $x340)))))))
(check-sat)

; 16:join:3:2
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun xi16 () Bool)
(declare-fun x16 () (_ BitVec 16))
(assert
 (let (($x333 (not xi16)))
(let (($x280 (and xi16 (= x16 (_ bv1 16)))))
(let (($x445 (or xi16 $x280)))
(and $x445 $x333)))))
(check-sat)

; 16:transfer:add:3:2
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun yi16 () Bool)
(declare-fun xi16 () Bool)
(declare-fun y16 () (_ BitVec 16))
(assert
 (let (($x302 (and xi16 yi16)))
(let (($x340 (not $x302)))
(and (and xi16 (and yi16 (= y16 (_ bv1 16)))) $x340))))
(check-sat)

; 16:transfer:sub:3:2
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun yi16 () Bool)
(declare-fun xi16 () Bool)
(declare-fun y16 () (_ BitVec 16))
(assert
 (let (($x302 (and xi16 yi16)))
(let (($x340 (not $x302)))
(and (and xi16 (and yi16 (= y16 (_ bv1 16)))) $x340))))
(check-sat)

; 16:transfer:mul:3:2
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun yi16 () Bool)
(declare-fun xi16 () Bool)
(declare-fun y16 () (_ BitVec 16))
(assert
 (let (($x302 (and xi16 yi16)))
(let (($x340 (not $x302)))
(and (and xi16 (and yi16 (= y16 (_ bv1 16)))) $x340))))
(check-sat)

; 16:transfer:and:3:2
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun yi16 () Bool)
(declare-fun xi16 () Bool)
(declare-fun y16 () (_ BitVec 16))
(assert
 (let (($x302 (and xi16 yi16)))
(let (($x340 (not $x302)))
(and (and xi16 (and yi16 (= y16 (_ bv1 16)))) $x340))))
(check-sat)

; 16:transfer:xor:3:2
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun yi16 () Bool)
(declare-fun xi16 () Bool)
(declare-fun y16 () (_ BitVec 16))
(assert
 (let (($x302 (and xi16 yi16)))
(let (($x340 (not $x302)))
(and (and xi16 (and yi16 (= y16 (_ bv1 16)))) $x340))))
(check-sat)

; 16:transfer:or:3:2
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun yi16 () Bool)
(declare-fun xi16 () Bool)
(declare-fun y16 () (_ BitVec 16))
(assert
 (let (($x302 (and xi16 yi16)))
(let (($x340 (not $x302)))
(and (and xi16 (and yi16 (= y16 (_ bv1 16)))) $x340))))
(check-sat)

; 16:join:3:3
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun xi16 () Bool)
(assert
 (let (($x333 (not xi16)))
(and (or xi16 xi16) $x333)))
(check-sat)

; 16:transfer:add:3:3
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun yi16 () Bool)
(declare-fun xi16 () Bool)
(assert
 (let (($x302 (and xi16 yi16)))
(let (($x340 (not $x302)))
(and $x302 $x340))))
(check-sat)

; 16:transfer:sub:3:3
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun yi16 () Bool)
(declare-fun xi16 () Bool)
(assert
 (let (($x302 (and xi16 yi16)))
(let (($x340 (not $x302)))
(and $x302 $x340))))
(check-sat)

; 16:transfer:mul:3:3
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun yi16 () Bool)
(declare-fun xi16 () Bool)
(assert
 (let (($x302 (and xi16 yi16)))
(let (($x340 (not $x302)))
(and $x302 $x340))))
(check-sat)

; 16:transfer:and:3:3
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun yi16 () Bool)
(declare-fun xi16 () Bool)
(assert
 (let (($x302 (and xi16 yi16)))
(let (($x340 (not $x302)))
(and $x302 $x340))))
(check-sat)

; 16:transfer:xor:3:3
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun yi16 () Bool)
(declare-fun xi16 () Bool)
(assert
 (let (($x302 (and xi16 yi16)))
(let (($x340 (not $x302)))
(and $x302 $x340))))
(check-sat)

; 16:transfer:or:3:3
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun yi16 () Bool)
(declare-fun xi16 () Bool)
(assert
 (let (($x302 (and xi16 yi16)))
(let (($x340 (not $x302)))
(and $x302 $x340))))
(check-sat)

; 16:same:add:3
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun xi16 () Bool)
(assert
 (let (($x333 (not xi16)))
(and xi16 $x333)))
(check-sat)

; 16:same:sub:3
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x16 () (_ BitVec 16))
(declare-fun xi16 () Bool)
(assert
 (let (($x365 (not (and xi16 (= (bvsub x16 x16) (_ bv0 16))))))
(and xi16 $x365)))
(check-sat)

; 16:same:mul:3
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun xi16 () Bool)
(assert
 (let (($x333 (not xi16)))
(and xi16 $x333)))
(check-sat)

; 16:same:and:3
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun xi16 () Bool)
(assert
 (let (($x333 (not xi16)))
(and xi16 $x333)))
(check-sat)

; 16:same:xor:3
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x16 () (_ BitVec 16))
(declare-fun xi16 () Bool)
(assert
 (let (($x378 (not (and xi16 (= (bvxor x16 x16) (_ bv0 16))))))
(and xi16 $x378)))
(check-sat)

; 16:same:or:3
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun xi16 () Bool)
(assert
 (let (($x333 (not xi16)))
(and xi16 $x333)))
(check-sat)

; 32:identity:add_zero
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x32 () (_ BitVec 32))
(assert
 (and (distinct (bvadd x32 (_ bv0 32)) x32) true))
(check-sat)

; 32:identity:zero_add
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x32 () (_ BitVec 32))
(assert
 (and (distinct (bvadd (_ bv0 32) x32) x32) true))
(check-sat)

; 32:identity:sub_zero
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x32 () (_ BitVec 32))
(assert
 (and (distinct (bvsub x32 (_ bv0 32)) x32) true))
(check-sat)

; 32:identity:mul_one
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x32 () (_ BitVec 32))
(assert
 (and (distinct (bvmul x32 (_ bv1 32)) x32) true))
(check-sat)

; 32:identity:one_mul
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x32 () (_ BitVec 32))
(assert
 (and (distinct (bvmul (_ bv1 32) x32) x32) true))
(check-sat)

; 32:identity:mul_zero
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x32 () (_ BitVec 32))
(assert
 (and (distinct (_ bv0 32) (bvmul x32 (_ bv0 32))) true))
(check-sat)

; 32:identity:zero_mul
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x32 () (_ BitVec 32))
(assert
 (and (distinct (_ bv0 32) (bvmul (_ bv0 32) x32)) true))
(check-sat)

; 32:identity:and_zero
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x32 () (_ BitVec 32))
(assert
 (and (distinct (_ bv0 32) (bvand x32 (_ bv0 32))) true))
(check-sat)

; 32:identity:zero_and
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x32 () (_ BitVec 32))
(assert
 (and (distinct (_ bv0 32) (bvand (_ bv0 32) x32)) true))
(check-sat)

; 32:identity:xor_zero
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x32 () (_ BitVec 32))
(assert
 (and (distinct (bvxor x32 (_ bv0 32)) x32) true))
(check-sat)

; 32:identity:zero_xor
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x32 () (_ BitVec 32))
(assert
 (and (distinct (bvxor (_ bv0 32) x32) x32) true))
(check-sat)

; 32:identity:or_zero
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x32 () (_ BitVec 32))
(assert
 (and (distinct (bvor x32 (_ bv0 32)) x32) true))
(check-sat)

; 32:identity:zero_or
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x32 () (_ BitVec 32))
(assert
 (and (distinct (bvor (_ bv0 32) x32) x32) true))
(check-sat)

; 32:identity:self_sub
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x32 () (_ BitVec 32))
(assert
 (let ((?x474 (bvsub x32 x32)))
(and (distinct (_ bv0 32) ?x474) true)))
(check-sat)

; 32:identity:self_xor
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x32 () (_ BitVec 32))
(assert
 (let ((?x475 (bvxor x32 x32)))
(and (distinct (_ bv0 32) ?x475) true)))
(check-sat)

; 32:identity:self_and
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x32 () (_ BitVec 32))
(assert
 (let ((?x476 (bvand x32 x32)))
(and (distinct ?x476 x32) true)))
(check-sat)

; 32:identity:self_or
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x32 () (_ BitVec 32))
(assert
 (let ((?x477 (bvor x32 x32)))
(and (distinct ?x477 x32) true)))
(check-sat)

; 32:join:0:0
(reset)
; benchmark generated from python API
(set-info :status unknown)
(assert
 (let (($x46 (not true)))
(and (or true true) $x46)))
(check-sat)

; 32:transfer:add:0:0
(reset)
; benchmark generated from python API
(set-info :status unknown)
(assert
 (let (($x46 (not true)))
(and (and true true) $x46)))
(check-sat)

; 32:transfer:sub:0:0
(reset)
; benchmark generated from python API
(set-info :status unknown)
(assert
 (let (($x46 (not true)))
(and (and true true) $x46)))
(check-sat)

; 32:transfer:mul:0:0
(reset)
; benchmark generated from python API
(set-info :status unknown)
(assert
 (let (($x46 (not true)))
(and (and true true) $x46)))
(check-sat)

; 32:transfer:and:0:0
(reset)
; benchmark generated from python API
(set-info :status unknown)
(assert
 (let (($x46 (not true)))
(and (and true true) $x46)))
(check-sat)

; 32:transfer:xor:0:0
(reset)
; benchmark generated from python API
(set-info :status unknown)
(assert
 (let (($x46 (not true)))
(and (and true true) $x46)))
(check-sat)

; 32:transfer:or:0:0
(reset)
; benchmark generated from python API
(set-info :status unknown)
(assert
 (let (($x46 (not true)))
(and (and true true) $x46)))
(check-sat)

; 32:join:0:1
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x32 () (_ BitVec 32))
(declare-fun xi32 () Bool)
(assert
 (let (($x46 (not true)))
(and (or true (and xi32 (= x32 (_ bv0 32)))) $x46)))
(check-sat)

; 32:transfer:add:0:1
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y32 () (_ BitVec 32))
(declare-fun yi32 () Bool)
(assert
 (let (($x46 (not true)))
(and (and true (and yi32 (= y32 (_ bv0 32)))) $x46)))
(check-sat)

; 32:transfer:sub:0:1
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y32 () (_ BitVec 32))
(declare-fun yi32 () Bool)
(assert
 (let (($x46 (not true)))
(and (and true (and yi32 (= y32 (_ bv0 32)))) $x46)))
(check-sat)

; 32:transfer:mul:0:1
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y32 () (_ BitVec 32))
(declare-fun yi32 () Bool)
(assert
 (let (($x46 (not true)))
(and (and true (and yi32 (= y32 (_ bv0 32)))) $x46)))
(check-sat)

; 32:transfer:and:0:1
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y32 () (_ BitVec 32))
(declare-fun yi32 () Bool)
(assert
 (let (($x46 (not true)))
(and (and true (and yi32 (= y32 (_ bv0 32)))) $x46)))
(check-sat)

; 32:transfer:xor:0:1
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y32 () (_ BitVec 32))
(declare-fun yi32 () Bool)
(assert
 (let (($x46 (not true)))
(and (and true (and yi32 (= y32 (_ bv0 32)))) $x46)))
(check-sat)

; 32:transfer:or:0:1
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y32 () (_ BitVec 32))
(declare-fun yi32 () Bool)
(assert
 (let (($x46 (not true)))
(and (and true (and yi32 (= y32 (_ bv0 32)))) $x46)))
(check-sat)

; 32:join:0:2
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x32 () (_ BitVec 32))
(declare-fun xi32 () Bool)
(assert
 (let (($x46 (not true)))
(and (or true (and xi32 (= x32 (_ bv1 32)))) $x46)))
(check-sat)

; 32:transfer:add:0:2
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y32 () (_ BitVec 32))
(declare-fun yi32 () Bool)
(assert
 (let (($x46 (not true)))
(and (and true (and yi32 (= y32 (_ bv1 32)))) $x46)))
(check-sat)

; 32:transfer:sub:0:2
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y32 () (_ BitVec 32))
(declare-fun yi32 () Bool)
(assert
 (let (($x46 (not true)))
(and (and true (and yi32 (= y32 (_ bv1 32)))) $x46)))
(check-sat)

; 32:transfer:mul:0:2
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y32 () (_ BitVec 32))
(declare-fun yi32 () Bool)
(assert
 (let (($x46 (not true)))
(and (and true (and yi32 (= y32 (_ bv1 32)))) $x46)))
(check-sat)

; 32:transfer:and:0:2
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y32 () (_ BitVec 32))
(declare-fun yi32 () Bool)
(assert
 (let (($x46 (not true)))
(and (and true (and yi32 (= y32 (_ bv1 32)))) $x46)))
(check-sat)

; 32:transfer:xor:0:2
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y32 () (_ BitVec 32))
(declare-fun yi32 () Bool)
(assert
 (let (($x46 (not true)))
(and (and true (and yi32 (= y32 (_ bv1 32)))) $x46)))
(check-sat)

; 32:transfer:or:0:2
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y32 () (_ BitVec 32))
(declare-fun yi32 () Bool)
(assert
 (let (($x46 (not true)))
(and (and true (and yi32 (= y32 (_ bv1 32)))) $x46)))
(check-sat)

; 32:join:0:3
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun xi32 () Bool)
(assert
 (let (($x46 (not true)))
(and (or true xi32) $x46)))
(check-sat)

; 32:transfer:add:0:3
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun yi32 () Bool)
(assert
 (let (($x46 (not true)))
(and (and true yi32) $x46)))
(check-sat)

; 32:transfer:sub:0:3
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun yi32 () Bool)
(assert
 (let (($x46 (not true)))
(and (and true yi32) $x46)))
(check-sat)

; 32:transfer:mul:0:3
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun yi32 () Bool)
(assert
 (let (($x46 (not true)))
(and (and true yi32) $x46)))
(check-sat)

; 32:transfer:and:0:3
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun yi32 () Bool)
(assert
 (let (($x46 (not true)))
(and (and true yi32) $x46)))
(check-sat)

; 32:transfer:xor:0:3
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun yi32 () Bool)
(assert
 (let (($x46 (not true)))
(and (and true yi32) $x46)))
(check-sat)

; 32:transfer:or:0:3
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun yi32 () Bool)
(assert
 (let (($x46 (not true)))
(and (and true yi32) $x46)))
(check-sat)

; 32:same:add:0
(reset)
; benchmark generated from python API
(set-info :status unknown)
(assert
 (let (($x46 (not true)))
(and true $x46)))
(check-sat)

; 32:same:sub:0
(reset)
; benchmark generated from python API
(set-info :status unknown)
(assert
 (let (($x46 (not true)))
(and true $x46)))
(check-sat)

; 32:same:mul:0
(reset)
; benchmark generated from python API
(set-info :status unknown)
(assert
 (let (($x46 (not true)))
(and true $x46)))
(check-sat)

; 32:same:and:0
(reset)
; benchmark generated from python API
(set-info :status unknown)
(assert
 (let (($x46 (not true)))
(and true $x46)))
(check-sat)

; 32:same:xor:0
(reset)
; benchmark generated from python API
(set-info :status unknown)
(assert
 (let (($x46 (not true)))
(and true $x46)))
(check-sat)

; 32:same:or:0
(reset)
; benchmark generated from python API
(set-info :status unknown)
(assert
 (let (($x46 (not true)))
(and true $x46)))
(check-sat)

; 32:join:1:0
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x32 () (_ BitVec 32))
(declare-fun xi32 () Bool)
(assert
 (let (($x46 (not true)))
(and (or (and xi32 (= x32 (_ bv0 32))) true) $x46)))
(check-sat)

; 32:transfer:add:1:0
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x32 () (_ BitVec 32))
(declare-fun xi32 () Bool)
(assert
 (let (($x46 (not true)))
(and (and (and xi32 (= x32 (_ bv0 32))) true) $x46)))
(check-sat)

; 32:transfer:sub:1:0
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x32 () (_ BitVec 32))
(declare-fun xi32 () Bool)
(assert
 (let (($x46 (not true)))
(and (and (and xi32 (= x32 (_ bv0 32))) true) $x46)))
(check-sat)

; 32:transfer:mul:1:0
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x32 () (_ BitVec 32))
(declare-fun xi32 () Bool)
(assert
 (let (($x46 (not true)))
(and (and (and xi32 (= x32 (_ bv0 32))) true) $x46)))
(check-sat)

; 32:transfer:and:1:0
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x32 () (_ BitVec 32))
(declare-fun xi32 () Bool)
(assert
 (let (($x46 (not true)))
(and (and (and xi32 (= x32 (_ bv0 32))) true) $x46)))
(check-sat)

; 32:transfer:xor:1:0
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x32 () (_ BitVec 32))
(declare-fun xi32 () Bool)
(assert
 (let (($x46 (not true)))
(and (and (and xi32 (= x32 (_ bv0 32))) true) $x46)))
(check-sat)

; 32:transfer:or:1:0
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x32 () (_ BitVec 32))
(declare-fun xi32 () Bool)
(assert
 (let (($x46 (not true)))
(and (and (and xi32 (= x32 (_ bv0 32))) true) $x46)))
(check-sat)

; 32:join:1:1
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x32 () (_ BitVec 32))
(declare-fun xi32 () Bool)
(assert
 (let (($x495 (= x32 (_ bv0 32))))
(let (($x496 (and xi32 $x495)))
(let (($x518 (not $x496)))
(and (or $x496 $x496) $x518)))))
(check-sat)

; 32:transfer:add:1:1
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y32 () (_ BitVec 32))
(declare-fun x32 () (_ BitVec 32))
(declare-fun yi32 () Bool)
(declare-fun xi32 () Bool)
(assert
 (let (($x499 (= y32 (_ bv0 32))))
(let (($x500 (and yi32 $x499)))
(let (($x495 (= x32 (_ bv0 32))))
(let (($x496 (and xi32 $x495)))
(let (($x522 (and $x496 $x500)))
(and $x522 (not (and (and xi32 yi32) (= (bvadd x32 y32) (_ bv0 32)))))))))))
(check-sat)

; 32:transfer:sub:1:1
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y32 () (_ BitVec 32))
(declare-fun x32 () (_ BitVec 32))
(declare-fun yi32 () Bool)
(declare-fun xi32 () Bool)
(assert
 (let (($x532 (not (and (and xi32 yi32) (= (bvsub x32 y32) (_ bv0 32))))))
(let (($x499 (= y32 (_ bv0 32))))
(let (($x500 (and yi32 $x499)))
(let (($x495 (= x32 (_ bv0 32))))
(let (($x496 (and xi32 $x495)))
(let (($x522 (and $x496 $x500)))
(and $x522 $x532))))))))
(check-sat)

; 32:transfer:mul:1:1
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y32 () (_ BitVec 32))
(declare-fun x32 () (_ BitVec 32))
(declare-fun yi32 () Bool)
(declare-fun xi32 () Bool)
(assert
 (let (($x537 (not (and (and xi32 yi32) (= (bvmul x32 y32) (_ bv0 32))))))
(let (($x499 (= y32 (_ bv0 32))))
(let (($x500 (and yi32 $x499)))
(let (($x495 (= x32 (_ bv0 32))))
(let (($x496 (and xi32 $x495)))
(let (($x522 (and $x496 $x500)))
(and $x522 $x537))))))))
(check-sat)

; 32:transfer:and:1:1
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y32 () (_ BitVec 32))
(declare-fun x32 () (_ BitVec 32))
(declare-fun yi32 () Bool)
(declare-fun xi32 () Bool)
(assert
 (let (($x542 (not (and (and xi32 yi32) (= (bvand x32 y32) (_ bv0 32))))))
(let (($x499 (= y32 (_ bv0 32))))
(let (($x500 (and yi32 $x499)))
(let (($x495 (= x32 (_ bv0 32))))
(let (($x496 (and xi32 $x495)))
(let (($x522 (and $x496 $x500)))
(and $x522 $x542))))))))
(check-sat)

; 32:transfer:xor:1:1
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y32 () (_ BitVec 32))
(declare-fun x32 () (_ BitVec 32))
(declare-fun yi32 () Bool)
(declare-fun xi32 () Bool)
(assert
 (let (($x547 (not (and (and xi32 yi32) (= (bvxor x32 y32) (_ bv0 32))))))
(let (($x499 (= y32 (_ bv0 32))))
(let (($x500 (and yi32 $x499)))
(let (($x495 (= x32 (_ bv0 32))))
(let (($x496 (and xi32 $x495)))
(let (($x522 (and $x496 $x500)))
(and $x522 $x547))))))))
(check-sat)

; 32:transfer:or:1:1
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y32 () (_ BitVec 32))
(declare-fun x32 () (_ BitVec 32))
(declare-fun yi32 () Bool)
(declare-fun xi32 () Bool)
(assert
 (let (($x499 (= y32 (_ bv0 32))))
(let (($x500 (and yi32 $x499)))
(let (($x495 (= x32 (_ bv0 32))))
(let (($x496 (and xi32 $x495)))
(let (($x522 (and $x496 $x500)))
(and $x522 (not (and (and xi32 yi32) (= (bvor x32 y32) (_ bv0 32)))))))))))
(check-sat)

; 32:join:1:2
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun xi32 () Bool)
(declare-fun x32 () (_ BitVec 32))
(assert
 (let (($x555 (not xi32)))
(let (($x502 (and xi32 (= x32 (_ bv1 32)))))
(let (($x496 (and xi32 (= x32 (_ bv0 32)))))
(let (($x554 (or $x496 $x502)))
(and $x554 $x555))))))
(check-sat)

; 32:transfer:add:1:2
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y32 () (_ BitVec 32))
(declare-fun x32 () (_ BitVec 32))
(declare-fun yi32 () Bool)
(declare-fun xi32 () Bool)
(assert
 (let (($x560 (not (and (and xi32 yi32) (= (bvadd x32 y32) (_ bv1 32))))))
(let (($x507 (= y32 (_ bv1 32))))
(let (($x508 (and yi32 $x507)))
(let (($x495 (= x32 (_ bv0 32))))
(let (($x496 (and xi32 $x495)))
(let (($x557 (and $x496 $x508)))
(and $x557 $x560))))))))
(check-sat)

; 32:transfer:sub:1:2
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun yi32 () Bool)
(declare-fun xi32 () Bool)
(declare-fun y32 () (_ BitVec 32))
(declare-fun x32 () (_ BitVec 32))
(assert
 (let (($x524 (and xi32 yi32)))
(let (($x562 (not $x524)))
(let (($x507 (= y32 (_ bv1 32))))
(let (($x508 (and yi32 $x507)))
(let (($x495 (= x32 (_ bv0 32))))
(let (($x496 (and xi32 $x495)))
(let (($x557 (and $x496 $x508)))
(and $x557 $x562)))))))))
(check-sat)

; 32:transfer:mul:1:2
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y32 () (_ BitVec 32))
(declare-fun x32 () (_ BitVec 32))
(declare-fun yi32 () Bool)
(declare-fun xi32 () Bool)
(assert
 (let (($x537 (not (and (and xi32 yi32) (= (bvmul x32 y32) (_ bv0 32))))))
(let (($x507 (= y32 (_ bv1 32))))
(let (($x508 (and yi32 $x507)))
(let (($x495 (= x32 (_ bv0 32))))
(let (($x496 (and xi32 $x495)))
(let (($x557 (and $x496 $x508)))
(and $x557 $x537))))))))
(check-sat)

; 32:transfer:and:1:2
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y32 () (_ BitVec 32))
(declare-fun x32 () (_ BitVec 32))
(declare-fun yi32 () Bool)
(declare-fun xi32 () Bool)
(assert
 (let (($x542 (not (and (and xi32 yi32) (= (bvand x32 y32) (_ bv0 32))))))
(let (($x507 (= y32 (_ bv1 32))))
(let (($x508 (and yi32 $x507)))
(let (($x495 (= x32 (_ bv0 32))))
(let (($x496 (and xi32 $x495)))
(let (($x557 (and $x496 $x508)))
(and $x557 $x542))))))))
(check-sat)

; 32:transfer:xor:1:2
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y32 () (_ BitVec 32))
(declare-fun x32 () (_ BitVec 32))
(declare-fun yi32 () Bool)
(declare-fun xi32 () Bool)
(assert
 (let (($x568 (not (and (and xi32 yi32) (= (bvxor x32 y32) (_ bv1 32))))))
(let (($x507 (= y32 (_ bv1 32))))
(let (($x508 (and yi32 $x507)))
(let (($x495 (= x32 (_ bv0 32))))
(let (($x496 (and xi32 $x495)))
(let (($x557 (and $x496 $x508)))
(and $x557 $x568))))))))
(check-sat)

; 32:transfer:or:1:2
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y32 () (_ BitVec 32))
(declare-fun x32 () (_ BitVec 32))
(declare-fun yi32 () Bool)
(declare-fun xi32 () Bool)
(assert
 (let (($x572 (not (and (and xi32 yi32) (= (bvor x32 y32) (_ bv1 32))))))
(let (($x507 (= y32 (_ bv1 32))))
(let (($x508 (and yi32 $x507)))
(let (($x495 (= x32 (_ bv0 32))))
(let (($x496 (and xi32 $x495)))
(let (($x557 (and $x496 $x508)))
(and $x557 $x572))))))))
(check-sat)

; 32:join:1:3
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun xi32 () Bool)
(declare-fun x32 () (_ BitVec 32))
(assert
 (let (($x555 (not xi32)))
(and (or (and xi32 (= x32 (_ bv0 32))) xi32) $x555)))
(check-sat)

; 32:transfer:add:1:3
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun yi32 () Bool)
(declare-fun xi32 () Bool)
(declare-fun x32 () (_ BitVec 32))
(assert
 (let (($x524 (and xi32 yi32)))
(let (($x562 (not $x524)))
(let (($x495 (= x32 (_ bv0 32))))
(let (($x496 (and xi32 $x495)))
(let (($x576 (and $x496 yi32)))
(and $x576 $x562)))))))
(check-sat)

; 32:transfer:sub:1:3
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun yi32 () Bool)
(declare-fun xi32 () Bool)
(declare-fun x32 () (_ BitVec 32))
(assert
 (let (($x524 (and xi32 yi32)))
(let (($x562 (not $x524)))
(let (($x495 (= x32 (_ bv0 32))))
(let (($x496 (and xi32 $x495)))
(let (($x576 (and $x496 yi32)))
(and $x576 $x562)))))))
(check-sat)

; 32:transfer:mul:1:3
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y32 () (_ BitVec 32))
(declare-fun x32 () (_ BitVec 32))
(declare-fun yi32 () Bool)
(declare-fun xi32 () Bool)
(assert
 (let (($x537 (not (and (and xi32 yi32) (= (bvmul x32 y32) (_ bv0 32))))))
(let (($x495 (= x32 (_ bv0 32))))
(let (($x496 (and xi32 $x495)))
(let (($x576 (and $x496 yi32)))
(and $x576 $x537))))))
(check-sat)

; 32:transfer:and:1:3
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y32 () (_ BitVec 32))
(declare-fun x32 () (_ BitVec 32))
(declare-fun yi32 () Bool)
(declare-fun xi32 () Bool)
(assert
 (let (($x542 (not (and (and xi32 yi32) (= (bvand x32 y32) (_ bv0 32))))))
(let (($x495 (= x32 (_ bv0 32))))
(let (($x496 (and xi32 $x495)))
(let (($x576 (and $x496 yi32)))
(and $x576 $x542))))))
(check-sat)

; 32:transfer:xor:1:3
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun yi32 () Bool)
(declare-fun xi32 () Bool)
(declare-fun x32 () (_ BitVec 32))
(assert
 (let (($x524 (and xi32 yi32)))
(let (($x562 (not $x524)))
(let (($x495 (= x32 (_ bv0 32))))
(let (($x496 (and xi32 $x495)))
(let (($x576 (and $x496 yi32)))
(and $x576 $x562)))))))
(check-sat)

; 32:transfer:or:1:3
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun yi32 () Bool)
(declare-fun xi32 () Bool)
(declare-fun x32 () (_ BitVec 32))
(assert
 (let (($x524 (and xi32 yi32)))
(let (($x562 (not $x524)))
(let (($x495 (= x32 (_ bv0 32))))
(let (($x496 (and xi32 $x495)))
(let (($x576 (and $x496 yi32)))
(and $x576 $x562)))))))
(check-sat)

; 32:same:add:1
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x32 () (_ BitVec 32))
(declare-fun xi32 () Bool)
(assert
 (let (($x495 (= x32 (_ bv0 32))))
(let (($x496 (and xi32 $x495)))
(and $x496 (not (and xi32 (= (bvadd x32 x32) (_ bv0 32))))))))
(check-sat)

; 32:same:sub:1
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x32 () (_ BitVec 32))
(declare-fun xi32 () Bool)
(assert
 (let (($x587 (not (and xi32 (= (bvsub x32 x32) (_ bv0 32))))))
(let (($x496 (and xi32 (= x32 (_ bv0 32)))))
(and $x496 $x587))))
(check-sat)

; 32:same:mul:1
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x32 () (_ BitVec 32))
(declare-fun xi32 () Bool)
(assert
 (let (($x592 (not (and xi32 (= (bvmul x32 x32) (_ bv0 32))))))
(let (($x495 (= x32 (_ bv0 32))))
(let (($x496 (and xi32 $x495)))
(and $x496 $x592)))))
(check-sat)

; 32:same:and:1
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x32 () (_ BitVec 32))
(declare-fun xi32 () Bool)
(assert
 (let (($x495 (= x32 (_ bv0 32))))
(let (($x496 (and xi32 $x495)))
(and $x496 (not (and xi32 (= (bvand x32 x32) (_ bv0 32))))))))
(check-sat)

; 32:same:xor:1
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x32 () (_ BitVec 32))
(declare-fun xi32 () Bool)
(assert
 (let (($x600 (not (and xi32 (= (bvxor x32 x32) (_ bv0 32))))))
(let (($x496 (and xi32 (= x32 (_ bv0 32)))))
(and $x496 $x600))))
(check-sat)

; 32:same:or:1
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x32 () (_ BitVec 32))
(declare-fun xi32 () Bool)
(assert
 (let (($x495 (= x32 (_ bv0 32))))
(let (($x496 (and xi32 $x495)))
(and $x496 (not (and xi32 (= (bvor x32 x32) (_ bv0 32))))))))
(check-sat)

; 32:join:2:0
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x32 () (_ BitVec 32))
(declare-fun xi32 () Bool)
(assert
 (let (($x46 (not true)))
(and (or (and xi32 (= x32 (_ bv1 32))) true) $x46)))
(check-sat)

; 32:transfer:add:2:0
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x32 () (_ BitVec 32))
(declare-fun xi32 () Bool)
(assert
 (let (($x46 (not true)))
(and (and (and xi32 (= x32 (_ bv1 32))) true) $x46)))
(check-sat)

; 32:transfer:sub:2:0
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x32 () (_ BitVec 32))
(declare-fun xi32 () Bool)
(assert
 (let (($x46 (not true)))
(and (and (and xi32 (= x32 (_ bv1 32))) true) $x46)))
(check-sat)

; 32:transfer:mul:2:0
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x32 () (_ BitVec 32))
(declare-fun xi32 () Bool)
(assert
 (let (($x46 (not true)))
(and (and (and xi32 (= x32 (_ bv1 32))) true) $x46)))
(check-sat)

; 32:transfer:and:2:0
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x32 () (_ BitVec 32))
(declare-fun xi32 () Bool)
(assert
 (let (($x46 (not true)))
(and (and (and xi32 (= x32 (_ bv1 32))) true) $x46)))
(check-sat)

; 32:transfer:xor:2:0
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x32 () (_ BitVec 32))
(declare-fun xi32 () Bool)
(assert
 (let (($x46 (not true)))
(and (and (and xi32 (= x32 (_ bv1 32))) true) $x46)))
(check-sat)

; 32:transfer:or:2:0
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x32 () (_ BitVec 32))
(declare-fun xi32 () Bool)
(assert
 (let (($x46 (not true)))
(and (and (and xi32 (= x32 (_ bv1 32))) true) $x46)))
(check-sat)

; 32:join:2:1
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun xi32 () Bool)
(declare-fun x32 () (_ BitVec 32))
(assert
 (let (($x555 (not xi32)))
(and (or (and xi32 (= x32 (_ bv1 32))) (and xi32 (= x32 (_ bv0 32)))) $x555)))
(check-sat)

; 32:transfer:add:2:1
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y32 () (_ BitVec 32))
(declare-fun x32 () (_ BitVec 32))
(declare-fun yi32 () Bool)
(declare-fun xi32 () Bool)
(assert
 (let (($x560 (not (and (and xi32 yi32) (= (bvadd x32 y32) (_ bv1 32))))))
(let (($x499 (= y32 (_ bv0 32))))
(let (($x500 (and yi32 $x499)))
(let (($x504 (= x32 (_ bv1 32))))
(let (($x502 (and xi32 $x504)))
(let (($x612 (and $x502 $x500)))
(and $x612 $x560))))))))
(check-sat)

; 32:transfer:sub:2:1
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y32 () (_ BitVec 32))
(declare-fun x32 () (_ BitVec 32))
(declare-fun yi32 () Bool)
(declare-fun xi32 () Bool)
(assert
 (let (($x499 (= y32 (_ bv0 32))))
(let (($x500 (and yi32 $x499)))
(let (($x504 (= x32 (_ bv1 32))))
(let (($x502 (and xi32 $x504)))
(let (($x612 (and $x502 $x500)))
(and $x612 (not (and (and xi32 yi32) (= (bvsub x32 y32) (_ bv1 32)))))))))))
(check-sat)

; 32:transfer:mul:2:1
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y32 () (_ BitVec 32))
(declare-fun x32 () (_ BitVec 32))
(declare-fun yi32 () Bool)
(declare-fun xi32 () Bool)
(assert
 (let (($x537 (not (and (and xi32 yi32) (= (bvmul x32 y32) (_ bv0 32))))))
(let (($x499 (= y32 (_ bv0 32))))
(let (($x500 (and yi32 $x499)))
(let (($x504 (= x32 (_ bv1 32))))
(let (($x502 (and xi32 $x504)))
(let (($x612 (and $x502 $x500)))
(and $x612 $x537))))))))
(check-sat)

; 32:transfer:and:2:1
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y32 () (_ BitVec 32))
(declare-fun x32 () (_ BitVec 32))
(declare-fun yi32 () Bool)
(declare-fun xi32 () Bool)
(assert
 (let (($x542 (not (and (and xi32 yi32) (= (bvand x32 y32) (_ bv0 32))))))
(let (($x499 (= y32 (_ bv0 32))))
(let (($x500 (and yi32 $x499)))
(let (($x504 (= x32 (_ bv1 32))))
(let (($x502 (and xi32 $x504)))
(let (($x612 (and $x502 $x500)))
(and $x612 $x542))))))))
(check-sat)

; 32:transfer:xor:2:1
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y32 () (_ BitVec 32))
(declare-fun x32 () (_ BitVec 32))
(declare-fun yi32 () Bool)
(declare-fun xi32 () Bool)
(assert
 (let (($x568 (not (and (and xi32 yi32) (= (bvxor x32 y32) (_ bv1 32))))))
(let (($x499 (= y32 (_ bv0 32))))
(let (($x500 (and yi32 $x499)))
(let (($x504 (= x32 (_ bv1 32))))
(let (($x502 (and xi32 $x504)))
(let (($x612 (and $x502 $x500)))
(and $x612 $x568))))))))
(check-sat)

; 32:transfer:or:2:1
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y32 () (_ BitVec 32))
(declare-fun x32 () (_ BitVec 32))
(declare-fun yi32 () Bool)
(declare-fun xi32 () Bool)
(assert
 (let (($x572 (not (and (and xi32 yi32) (= (bvor x32 y32) (_ bv1 32))))))
(let (($x499 (= y32 (_ bv0 32))))
(let (($x500 (and yi32 $x499)))
(let (($x504 (= x32 (_ bv1 32))))
(let (($x502 (and xi32 $x504)))
(let (($x612 (and $x502 $x500)))
(and $x612 $x572))))))))
(check-sat)

; 32:join:2:2
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x32 () (_ BitVec 32))
(declare-fun xi32 () Bool)
(assert
 (let (($x504 (= x32 (_ bv1 32))))
(let (($x502 (and xi32 $x504)))
(let (($x623 (not $x502)))
(and (or $x502 $x502) $x623)))))
(check-sat)

; 32:transfer:add:2:2
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun yi32 () Bool)
(declare-fun xi32 () Bool)
(declare-fun y32 () (_ BitVec 32))
(declare-fun x32 () (_ BitVec 32))
(assert
 (let (($x524 (and xi32 yi32)))
(let (($x562 (not $x524)))
(let (($x507 (= y32 (_ bv1 32))))
(let (($x508 (and yi32 $x507)))
(let (($x504 (= x32 (_ bv1 32))))
(let (($x502 (and xi32 $x504)))
(let (($x625 (and $x502 $x508)))
(and $x625 $x562)))))))))
(check-sat)

; 32:transfer:sub:2:2
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y32 () (_ BitVec 32))
(declare-fun x32 () (_ BitVec 32))
(declare-fun yi32 () Bool)
(declare-fun xi32 () Bool)
(assert
 (let (($x532 (not (and (and xi32 yi32) (= (bvsub x32 y32) (_ bv0 32))))))
(let (($x507 (= y32 (_ bv1 32))))
(let (($x508 (and yi32 $x507)))
(let (($x504 (= x32 (_ bv1 32))))
(let (($x502 (and xi32 $x504)))
(let (($x625 (and $x502 $x508)))
(and $x625 $x532))))))))
(check-sat)

; 32:transfer:mul:2:2
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y32 () (_ BitVec 32))
(declare-fun x32 () (_ BitVec 32))
(declare-fun yi32 () Bool)
(declare-fun xi32 () Bool)
(assert
 (let (($x507 (= y32 (_ bv1 32))))
(let (($x508 (and yi32 $x507)))
(let (($x504 (= x32 (_ bv1 32))))
(let (($x502 (and xi32 $x504)))
(let (($x625 (and $x502 $x508)))
(and $x625 (not (and (and xi32 yi32) (= (bvmul x32 y32) (_ bv1 32)))))))))))
(check-sat)

; 32:transfer:and:2:2
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y32 () (_ BitVec 32))
(declare-fun x32 () (_ BitVec 32))
(declare-fun yi32 () Bool)
(declare-fun xi32 () Bool)
(assert
 (let (($x507 (= y32 (_ bv1 32))))
(let (($x508 (and yi32 $x507)))
(let (($x504 (= x32 (_ bv1 32))))
(let (($x502 (and xi32 $x504)))
(let (($x625 (and $x502 $x508)))
(and $x625 (not (and (and xi32 yi32) (= (bvand x32 y32) (_ bv1 32)))))))))))
(check-sat)

; 32:transfer:xor:2:2
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y32 () (_ BitVec 32))
(declare-fun x32 () (_ BitVec 32))
(declare-fun yi32 () Bool)
(declare-fun xi32 () Bool)
(assert
 (let (($x547 (not (and (and xi32 yi32) (= (bvxor x32 y32) (_ bv0 32))))))
(let (($x507 (= y32 (_ bv1 32))))
(let (($x508 (and yi32 $x507)))
(let (($x504 (= x32 (_ bv1 32))))
(let (($x502 (and xi32 $x504)))
(let (($x625 (and $x502 $x508)))
(and $x625 $x547))))))))
(check-sat)

; 32:transfer:or:2:2
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y32 () (_ BitVec 32))
(declare-fun x32 () (_ BitVec 32))
(declare-fun yi32 () Bool)
(declare-fun xi32 () Bool)
(assert
 (let (($x572 (not (and (and xi32 yi32) (= (bvor x32 y32) (_ bv1 32))))))
(let (($x507 (= y32 (_ bv1 32))))
(let (($x508 (and yi32 $x507)))
(let (($x504 (= x32 (_ bv1 32))))
(let (($x502 (and xi32 $x504)))
(let (($x625 (and $x502 $x508)))
(and $x625 $x572))))))))
(check-sat)

; 32:join:2:3
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun xi32 () Bool)
(declare-fun x32 () (_ BitVec 32))
(assert
 (let (($x555 (not xi32)))
(and (or (and xi32 (= x32 (_ bv1 32))) xi32) $x555)))
(check-sat)

; 32:transfer:add:2:3
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun yi32 () Bool)
(declare-fun xi32 () Bool)
(declare-fun x32 () (_ BitVec 32))
(assert
 (let (($x524 (and xi32 yi32)))
(let (($x562 (not $x524)))
(and (and (and xi32 (= x32 (_ bv1 32))) yi32) $x562))))
(check-sat)

; 32:transfer:sub:2:3
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun yi32 () Bool)
(declare-fun xi32 () Bool)
(declare-fun x32 () (_ BitVec 32))
(assert
 (let (($x524 (and xi32 yi32)))
(let (($x562 (not $x524)))
(and (and (and xi32 (= x32 (_ bv1 32))) yi32) $x562))))
(check-sat)

; 32:transfer:mul:2:3
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun yi32 () Bool)
(declare-fun xi32 () Bool)
(declare-fun x32 () (_ BitVec 32))
(assert
 (let (($x524 (and xi32 yi32)))
(let (($x562 (not $x524)))
(and (and (and xi32 (= x32 (_ bv1 32))) yi32) $x562))))
(check-sat)

; 32:transfer:and:2:3
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun yi32 () Bool)
(declare-fun xi32 () Bool)
(declare-fun x32 () (_ BitVec 32))
(assert
 (let (($x524 (and xi32 yi32)))
(let (($x562 (not $x524)))
(and (and (and xi32 (= x32 (_ bv1 32))) yi32) $x562))))
(check-sat)

; 32:transfer:xor:2:3
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun yi32 () Bool)
(declare-fun xi32 () Bool)
(declare-fun x32 () (_ BitVec 32))
(assert
 (let (($x524 (and xi32 yi32)))
(let (($x562 (not $x524)))
(and (and (and xi32 (= x32 (_ bv1 32))) yi32) $x562))))
(check-sat)

; 32:transfer:or:2:3
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun yi32 () Bool)
(declare-fun xi32 () Bool)
(declare-fun x32 () (_ BitVec 32))
(assert
 (let (($x524 (and xi32 yi32)))
(let (($x562 (not $x524)))
(and (and (and xi32 (= x32 (_ bv1 32))) yi32) $x562))))
(check-sat)

; 32:same:add:2
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun xi32 () Bool)
(declare-fun x32 () (_ BitVec 32))
(assert
 (let (($x555 (not xi32)))
(let (($x502 (and xi32 (= x32 (_ bv1 32)))))
(and $x502 $x555))))
(check-sat)

; 32:same:sub:2
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x32 () (_ BitVec 32))
(declare-fun xi32 () Bool)
(assert
 (let (($x587 (not (and xi32 (= (bvsub x32 x32) (_ bv0 32))))))
(let (($x502 (and xi32 (= x32 (_ bv1 32)))))
(and $x502 $x587))))
(check-sat)

; 32:same:mul:2
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x32 () (_ BitVec 32))
(declare-fun xi32 () Bool)
(assert
 (let (($x646 (not (and xi32 (= (bvmul x32 x32) (_ bv1 32))))))
(let (($x504 (= x32 (_ bv1 32))))
(let (($x502 (and xi32 $x504)))
(and $x502 $x646)))))
(check-sat)

; 32:same:and:2
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x32 () (_ BitVec 32))
(declare-fun xi32 () Bool)
(assert
 (let (($x504 (= x32 (_ bv1 32))))
(let (($x502 (and xi32 $x504)))
(and $x502 (not (and xi32 (= (bvand x32 x32) (_ bv1 32))))))))
(check-sat)

; 32:same:xor:2
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x32 () (_ BitVec 32))
(declare-fun xi32 () Bool)
(assert
 (let (($x600 (not (and xi32 (= (bvxor x32 x32) (_ bv0 32))))))
(let (($x502 (and xi32 (= x32 (_ bv1 32)))))
(and $x502 $x600))))
(check-sat)

; 32:same:or:2
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x32 () (_ BitVec 32))
(declare-fun xi32 () Bool)
(assert
 (let (($x504 (= x32 (_ bv1 32))))
(let (($x502 (and xi32 $x504)))
(and $x502 (not (and xi32 (= (bvor x32 x32) (_ bv1 32))))))))
(check-sat)

; 32:join:3:0
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun xi32 () Bool)
(assert
 (let (($x46 (not true)))
(and (or xi32 true) $x46)))
(check-sat)

; 32:transfer:add:3:0
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun xi32 () Bool)
(assert
 (let (($x46 (not true)))
(and (and xi32 true) $x46)))
(check-sat)

; 32:transfer:sub:3:0
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun xi32 () Bool)
(assert
 (let (($x46 (not true)))
(and (and xi32 true) $x46)))
(check-sat)

; 32:transfer:mul:3:0
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun xi32 () Bool)
(assert
 (let (($x46 (not true)))
(and (and xi32 true) $x46)))
(check-sat)

; 32:transfer:and:3:0
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun xi32 () Bool)
(assert
 (let (($x46 (not true)))
(and (and xi32 true) $x46)))
(check-sat)

; 32:transfer:xor:3:0
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun xi32 () Bool)
(assert
 (let (($x46 (not true)))
(and (and xi32 true) $x46)))
(check-sat)

; 32:transfer:or:3:0
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun xi32 () Bool)
(assert
 (let (($x46 (not true)))
(and (and xi32 true) $x46)))
(check-sat)

; 32:join:3:1
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun xi32 () Bool)
(declare-fun x32 () (_ BitVec 32))
(assert
 (let (($x555 (not xi32)))
(let (($x496 (and xi32 (= x32 (_ bv0 32)))))
(let (($x661 (or xi32 $x496)))
(and $x661 $x555)))))
(check-sat)

; 32:transfer:add:3:1
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun yi32 () Bool)
(declare-fun xi32 () Bool)
(declare-fun y32 () (_ BitVec 32))
(assert
 (let (($x524 (and xi32 yi32)))
(let (($x562 (not $x524)))
(let (($x499 (= y32 (_ bv0 32))))
(let (($x500 (and yi32 $x499)))
(let (($x663 (and xi32 $x500)))
(and $x663 $x562)))))))
(check-sat)

; 32:transfer:sub:3:1
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun yi32 () Bool)
(declare-fun xi32 () Bool)
(declare-fun y32 () (_ BitVec 32))
(assert
 (let (($x524 (and xi32 yi32)))
(let (($x562 (not $x524)))
(let (($x499 (= y32 (_ bv0 32))))
(let (($x500 (and yi32 $x499)))
(let (($x663 (and xi32 $x500)))
(and $x663 $x562)))))))
(check-sat)

; 32:transfer:mul:3:1
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y32 () (_ BitVec 32))
(declare-fun x32 () (_ BitVec 32))
(declare-fun yi32 () Bool)
(declare-fun xi32 () Bool)
(assert
 (let (($x537 (not (and (and xi32 yi32) (= (bvmul x32 y32) (_ bv0 32))))))
(let (($x499 (= y32 (_ bv0 32))))
(let (($x500 (and yi32 $x499)))
(let (($x663 (and xi32 $x500)))
(and $x663 $x537))))))
(check-sat)

; 32:transfer:and:3:1
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y32 () (_ BitVec 32))
(declare-fun x32 () (_ BitVec 32))
(declare-fun yi32 () Bool)
(declare-fun xi32 () Bool)
(assert
 (let (($x542 (not (and (and xi32 yi32) (= (bvand x32 y32) (_ bv0 32))))))
(let (($x499 (= y32 (_ bv0 32))))
(let (($x500 (and yi32 $x499)))
(let (($x663 (and xi32 $x500)))
(and $x663 $x542))))))
(check-sat)

; 32:transfer:xor:3:1
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun yi32 () Bool)
(declare-fun xi32 () Bool)
(declare-fun y32 () (_ BitVec 32))
(assert
 (let (($x524 (and xi32 yi32)))
(let (($x562 (not $x524)))
(let (($x499 (= y32 (_ bv0 32))))
(let (($x500 (and yi32 $x499)))
(let (($x663 (and xi32 $x500)))
(and $x663 $x562)))))))
(check-sat)

; 32:transfer:or:3:1
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun yi32 () Bool)
(declare-fun xi32 () Bool)
(declare-fun y32 () (_ BitVec 32))
(assert
 (let (($x524 (and xi32 yi32)))
(let (($x562 (not $x524)))
(let (($x499 (= y32 (_ bv0 32))))
(let (($x500 (and yi32 $x499)))
(let (($x663 (and xi32 $x500)))
(and $x663 $x562)))))))
(check-sat)

; 32:join:3:2
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun xi32 () Bool)
(declare-fun x32 () (_ BitVec 32))
(assert
 (let (($x555 (not xi32)))
(let (($x502 (and xi32 (= x32 (_ bv1 32)))))
(let (($x667 (or xi32 $x502)))
(and $x667 $x555)))))
(check-sat)

; 32:transfer:add:3:2
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun yi32 () Bool)
(declare-fun xi32 () Bool)
(declare-fun y32 () (_ BitVec 32))
(assert
 (let (($x524 (and xi32 yi32)))
(let (($x562 (not $x524)))
(and (and xi32 (and yi32 (= y32 (_ bv1 32)))) $x562))))
(check-sat)

; 32:transfer:sub:3:2
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun yi32 () Bool)
(declare-fun xi32 () Bool)
(declare-fun y32 () (_ BitVec 32))
(assert
 (let (($x524 (and xi32 yi32)))
(let (($x562 (not $x524)))
(and (and xi32 (and yi32 (= y32 (_ bv1 32)))) $x562))))
(check-sat)

; 32:transfer:mul:3:2
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun yi32 () Bool)
(declare-fun xi32 () Bool)
(declare-fun y32 () (_ BitVec 32))
(assert
 (let (($x524 (and xi32 yi32)))
(let (($x562 (not $x524)))
(and (and xi32 (and yi32 (= y32 (_ bv1 32)))) $x562))))
(check-sat)

; 32:transfer:and:3:2
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun yi32 () Bool)
(declare-fun xi32 () Bool)
(declare-fun y32 () (_ BitVec 32))
(assert
 (let (($x524 (and xi32 yi32)))
(let (($x562 (not $x524)))
(and (and xi32 (and yi32 (= y32 (_ bv1 32)))) $x562))))
(check-sat)

; 32:transfer:xor:3:2
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun yi32 () Bool)
(declare-fun xi32 () Bool)
(declare-fun y32 () (_ BitVec 32))
(assert
 (let (($x524 (and xi32 yi32)))
(let (($x562 (not $x524)))
(and (and xi32 (and yi32 (= y32 (_ bv1 32)))) $x562))))
(check-sat)

; 32:transfer:or:3:2
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun yi32 () Bool)
(declare-fun xi32 () Bool)
(declare-fun y32 () (_ BitVec 32))
(assert
 (let (($x524 (and xi32 yi32)))
(let (($x562 (not $x524)))
(and (and xi32 (and yi32 (= y32 (_ bv1 32)))) $x562))))
(check-sat)

; 32:join:3:3
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun xi32 () Bool)
(assert
 (let (($x555 (not xi32)))
(and (or xi32 xi32) $x555)))
(check-sat)

; 32:transfer:add:3:3
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun yi32 () Bool)
(declare-fun xi32 () Bool)
(assert
 (let (($x524 (and xi32 yi32)))
(let (($x562 (not $x524)))
(and $x524 $x562))))
(check-sat)

; 32:transfer:sub:3:3
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun yi32 () Bool)
(declare-fun xi32 () Bool)
(assert
 (let (($x524 (and xi32 yi32)))
(let (($x562 (not $x524)))
(and $x524 $x562))))
(check-sat)

; 32:transfer:mul:3:3
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun yi32 () Bool)
(declare-fun xi32 () Bool)
(assert
 (let (($x524 (and xi32 yi32)))
(let (($x562 (not $x524)))
(and $x524 $x562))))
(check-sat)

; 32:transfer:and:3:3
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun yi32 () Bool)
(declare-fun xi32 () Bool)
(assert
 (let (($x524 (and xi32 yi32)))
(let (($x562 (not $x524)))
(and $x524 $x562))))
(check-sat)

; 32:transfer:xor:3:3
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun yi32 () Bool)
(declare-fun xi32 () Bool)
(assert
 (let (($x524 (and xi32 yi32)))
(let (($x562 (not $x524)))
(and $x524 $x562))))
(check-sat)

; 32:transfer:or:3:3
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun yi32 () Bool)
(declare-fun xi32 () Bool)
(assert
 (let (($x524 (and xi32 yi32)))
(let (($x562 (not $x524)))
(and $x524 $x562))))
(check-sat)

; 32:same:add:3
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun xi32 () Bool)
(assert
 (let (($x555 (not xi32)))
(and xi32 $x555)))
(check-sat)

; 32:same:sub:3
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x32 () (_ BitVec 32))
(declare-fun xi32 () Bool)
(assert
 (let (($x587 (not (and xi32 (= (bvsub x32 x32) (_ bv0 32))))))
(and xi32 $x587)))
(check-sat)

; 32:same:mul:3
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun xi32 () Bool)
(assert
 (let (($x555 (not xi32)))
(and xi32 $x555)))
(check-sat)

; 32:same:and:3
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun xi32 () Bool)
(assert
 (let (($x555 (not xi32)))
(and xi32 $x555)))
(check-sat)

; 32:same:xor:3
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x32 () (_ BitVec 32))
(declare-fun xi32 () Bool)
(assert
 (let (($x600 (not (and xi32 (= (bvxor x32 x32) (_ bv0 32))))))
(and xi32 $x600)))
(check-sat)

; 32:same:or:3
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun xi32 () Bool)
(assert
 (let (($x555 (not xi32)))
(and xi32 $x555)))
(check-sat)

; 64:identity:add_zero
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x64 () (_ BitVec 64))
(assert
 (let ((?x682 (bvadd x64 (_ bv0 64))))
(and (distinct ?x682 x64) true)))
(check-sat)

; 64:identity:zero_add
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x64 () (_ BitVec 64))
(assert
 (let ((?x683 (bvadd (_ bv0 64) x64)))
(and (distinct ?x683 x64) true)))
(check-sat)

; 64:identity:sub_zero
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x64 () (_ BitVec 64))
(assert
 (let ((?x684 (bvsub x64 (_ bv0 64))))
(and (distinct ?x684 x64) true)))
(check-sat)

; 64:identity:mul_one
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x64 () (_ BitVec 64))
(assert
 (let ((?x686 (bvmul x64 (_ bv1 64))))
(and (distinct ?x686 x64) true)))
(check-sat)

; 64:identity:one_mul
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x64 () (_ BitVec 64))
(assert
 (let ((?x687 (bvmul (_ bv1 64) x64)))
(and (distinct ?x687 x64) true)))
(check-sat)

; 64:identity:mul_zero
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x64 () (_ BitVec 64))
(assert
 (let ((?x688 (bvmul x64 (_ bv0 64))))
(and (distinct (_ bv0 64) ?x688) true)))
(check-sat)

; 64:identity:zero_mul
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x64 () (_ BitVec 64))
(assert
 (let ((?x689 (bvmul (_ bv0 64) x64)))
(and (distinct (_ bv0 64) ?x689) true)))
(check-sat)

; 64:identity:and_zero
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x64 () (_ BitVec 64))
(assert
 (let ((?x690 (bvand x64 (_ bv0 64))))
(and (distinct (_ bv0 64) ?x690) true)))
(check-sat)

; 64:identity:zero_and
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x64 () (_ BitVec 64))
(assert
 (let ((?x691 (bvand (_ bv0 64) x64)))
(and (distinct (_ bv0 64) ?x691) true)))
(check-sat)

; 64:identity:xor_zero
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x64 () (_ BitVec 64))
(assert
 (let ((?x692 (bvxor x64 (_ bv0 64))))
(and (distinct ?x692 x64) true)))
(check-sat)

; 64:identity:zero_xor
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x64 () (_ BitVec 64))
(assert
 (let ((?x693 (bvxor (_ bv0 64) x64)))
(and (distinct ?x693 x64) true)))
(check-sat)

; 64:identity:or_zero
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x64 () (_ BitVec 64))
(assert
 (let ((?x694 (bvor x64 (_ bv0 64))))
(and (distinct ?x694 x64) true)))
(check-sat)

; 64:identity:zero_or
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x64 () (_ BitVec 64))
(assert
 (let ((?x695 (bvor (_ bv0 64) x64)))
(and (distinct ?x695 x64) true)))
(check-sat)

; 64:identity:self_sub
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x64 () (_ BitVec 64))
(assert
 (let ((?x696 (bvsub x64 x64)))
(and (distinct (_ bv0 64) ?x696) true)))
(check-sat)

; 64:identity:self_xor
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x64 () (_ BitVec 64))
(assert
 (let ((?x697 (bvxor x64 x64)))
(and (distinct (_ bv0 64) ?x697) true)))
(check-sat)

; 64:identity:self_and
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x64 () (_ BitVec 64))
(assert
 (let ((?x698 (bvand x64 x64)))
(and (distinct ?x698 x64) true)))
(check-sat)

; 64:identity:self_or
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x64 () (_ BitVec 64))
(assert
 (let ((?x699 (bvor x64 x64)))
(and (distinct ?x699 x64) true)))
(check-sat)

; 64:join:0:0
(reset)
; benchmark generated from python API
(set-info :status unknown)
(assert
 (let (($x46 (not true)))
(and (or true true) $x46)))
(check-sat)

; 64:transfer:add:0:0
(reset)
; benchmark generated from python API
(set-info :status unknown)
(assert
 (let (($x46 (not true)))
(and (and true true) $x46)))
(check-sat)

; 64:transfer:sub:0:0
(reset)
; benchmark generated from python API
(set-info :status unknown)
(assert
 (let (($x46 (not true)))
(and (and true true) $x46)))
(check-sat)

; 64:transfer:mul:0:0
(reset)
; benchmark generated from python API
(set-info :status unknown)
(assert
 (let (($x46 (not true)))
(and (and true true) $x46)))
(check-sat)

; 64:transfer:and:0:0
(reset)
; benchmark generated from python API
(set-info :status unknown)
(assert
 (let (($x46 (not true)))
(and (and true true) $x46)))
(check-sat)

; 64:transfer:xor:0:0
(reset)
; benchmark generated from python API
(set-info :status unknown)
(assert
 (let (($x46 (not true)))
(and (and true true) $x46)))
(check-sat)

; 64:transfer:or:0:0
(reset)
; benchmark generated from python API
(set-info :status unknown)
(assert
 (let (($x46 (not true)))
(and (and true true) $x46)))
(check-sat)

; 64:join:0:1
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x64 () (_ BitVec 64))
(declare-fun xi64 () Bool)
(assert
 (let (($x46 (not true)))
(and (or true (and xi64 (= x64 (_ bv0 64)))) $x46)))
(check-sat)

; 64:transfer:add:0:1
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y64 () (_ BitVec 64))
(declare-fun yi64 () Bool)
(assert
 (let (($x46 (not true)))
(and (and true (and yi64 (= y64 (_ bv0 64)))) $x46)))
(check-sat)

; 64:transfer:sub:0:1
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y64 () (_ BitVec 64))
(declare-fun yi64 () Bool)
(assert
 (let (($x46 (not true)))
(and (and true (and yi64 (= y64 (_ bv0 64)))) $x46)))
(check-sat)

; 64:transfer:mul:0:1
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y64 () (_ BitVec 64))
(declare-fun yi64 () Bool)
(assert
 (let (($x46 (not true)))
(and (and true (and yi64 (= y64 (_ bv0 64)))) $x46)))
(check-sat)

; 64:transfer:and:0:1
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y64 () (_ BitVec 64))
(declare-fun yi64 () Bool)
(assert
 (let (($x46 (not true)))
(and (and true (and yi64 (= y64 (_ bv0 64)))) $x46)))
(check-sat)

; 64:transfer:xor:0:1
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y64 () (_ BitVec 64))
(declare-fun yi64 () Bool)
(assert
 (let (($x46 (not true)))
(and (and true (and yi64 (= y64 (_ bv0 64)))) $x46)))
(check-sat)

; 64:transfer:or:0:1
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y64 () (_ BitVec 64))
(declare-fun yi64 () Bool)
(assert
 (let (($x46 (not true)))
(and (and true (and yi64 (= y64 (_ bv0 64)))) $x46)))
(check-sat)

; 64:join:0:2
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x64 () (_ BitVec 64))
(declare-fun xi64 () Bool)
(assert
 (let (($x46 (not true)))
(and (or true (and xi64 (= x64 (_ bv1 64)))) $x46)))
(check-sat)

; 64:transfer:add:0:2
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y64 () (_ BitVec 64))
(declare-fun yi64 () Bool)
(assert
 (let (($x46 (not true)))
(and (and true (and yi64 (= y64 (_ bv1 64)))) $x46)))
(check-sat)

; 64:transfer:sub:0:2
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y64 () (_ BitVec 64))
(declare-fun yi64 () Bool)
(assert
 (let (($x46 (not true)))
(and (and true (and yi64 (= y64 (_ bv1 64)))) $x46)))
(check-sat)

; 64:transfer:mul:0:2
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y64 () (_ BitVec 64))
(declare-fun yi64 () Bool)
(assert
 (let (($x46 (not true)))
(and (and true (and yi64 (= y64 (_ bv1 64)))) $x46)))
(check-sat)

; 64:transfer:and:0:2
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y64 () (_ BitVec 64))
(declare-fun yi64 () Bool)
(assert
 (let (($x46 (not true)))
(and (and true (and yi64 (= y64 (_ bv1 64)))) $x46)))
(check-sat)

; 64:transfer:xor:0:2
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y64 () (_ BitVec 64))
(declare-fun yi64 () Bool)
(assert
 (let (($x46 (not true)))
(and (and true (and yi64 (= y64 (_ bv1 64)))) $x46)))
(check-sat)

; 64:transfer:or:0:2
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y64 () (_ BitVec 64))
(declare-fun yi64 () Bool)
(assert
 (let (($x46 (not true)))
(and (and true (and yi64 (= y64 (_ bv1 64)))) $x46)))
(check-sat)

; 64:join:0:3
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun xi64 () Bool)
(assert
 (let (($x46 (not true)))
(and (or true xi64) $x46)))
(check-sat)

; 64:transfer:add:0:3
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun yi64 () Bool)
(assert
 (let (($x46 (not true)))
(and (and true yi64) $x46)))
(check-sat)

; 64:transfer:sub:0:3
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun yi64 () Bool)
(assert
 (let (($x46 (not true)))
(and (and true yi64) $x46)))
(check-sat)

; 64:transfer:mul:0:3
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun yi64 () Bool)
(assert
 (let (($x46 (not true)))
(and (and true yi64) $x46)))
(check-sat)

; 64:transfer:and:0:3
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun yi64 () Bool)
(assert
 (let (($x46 (not true)))
(and (and true yi64) $x46)))
(check-sat)

; 64:transfer:xor:0:3
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun yi64 () Bool)
(assert
 (let (($x46 (not true)))
(and (and true yi64) $x46)))
(check-sat)

; 64:transfer:or:0:3
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun yi64 () Bool)
(assert
 (let (($x46 (not true)))
(and (and true yi64) $x46)))
(check-sat)

; 64:same:add:0
(reset)
; benchmark generated from python API
(set-info :status unknown)
(assert
 (let (($x46 (not true)))
(and true $x46)))
(check-sat)

; 64:same:sub:0
(reset)
; benchmark generated from python API
(set-info :status unknown)
(assert
 (let (($x46 (not true)))
(and true $x46)))
(check-sat)

; 64:same:mul:0
(reset)
; benchmark generated from python API
(set-info :status unknown)
(assert
 (let (($x46 (not true)))
(and true $x46)))
(check-sat)

; 64:same:and:0
(reset)
; benchmark generated from python API
(set-info :status unknown)
(assert
 (let (($x46 (not true)))
(and true $x46)))
(check-sat)

; 64:same:xor:0
(reset)
; benchmark generated from python API
(set-info :status unknown)
(assert
 (let (($x46 (not true)))
(and true $x46)))
(check-sat)

; 64:same:or:0
(reset)
; benchmark generated from python API
(set-info :status unknown)
(assert
 (let (($x46 (not true)))
(and true $x46)))
(check-sat)

; 64:join:1:0
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x64 () (_ BitVec 64))
(declare-fun xi64 () Bool)
(assert
 (let (($x46 (not true)))
(and (or (and xi64 (= x64 (_ bv0 64))) true) $x46)))
(check-sat)

; 64:transfer:add:1:0
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x64 () (_ BitVec 64))
(declare-fun xi64 () Bool)
(assert
 (let (($x46 (not true)))
(and (and (and xi64 (= x64 (_ bv0 64))) true) $x46)))
(check-sat)

; 64:transfer:sub:1:0
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x64 () (_ BitVec 64))
(declare-fun xi64 () Bool)
(assert
 (let (($x46 (not true)))
(and (and (and xi64 (= x64 (_ bv0 64))) true) $x46)))
(check-sat)

; 64:transfer:mul:1:0
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x64 () (_ BitVec 64))
(declare-fun xi64 () Bool)
(assert
 (let (($x46 (not true)))
(and (and (and xi64 (= x64 (_ bv0 64))) true) $x46)))
(check-sat)

; 64:transfer:and:1:0
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x64 () (_ BitVec 64))
(declare-fun xi64 () Bool)
(assert
 (let (($x46 (not true)))
(and (and (and xi64 (= x64 (_ bv0 64))) true) $x46)))
(check-sat)

; 64:transfer:xor:1:0
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x64 () (_ BitVec 64))
(declare-fun xi64 () Bool)
(assert
 (let (($x46 (not true)))
(and (and (and xi64 (= x64 (_ bv0 64))) true) $x46)))
(check-sat)

; 64:transfer:or:1:0
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x64 () (_ BitVec 64))
(declare-fun xi64 () Bool)
(assert
 (let (($x46 (not true)))
(and (and (and xi64 (= x64 (_ bv0 64))) true) $x46)))
(check-sat)

; 64:join:1:1
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x64 () (_ BitVec 64))
(declare-fun xi64 () Bool)
(assert
 (let (($x717 (= x64 (_ bv0 64))))
(let (($x718 (and xi64 $x717)))
(let (($x740 (not $x718)))
(and (or $x718 $x718) $x740)))))
(check-sat)

; 64:transfer:add:1:1
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y64 () (_ BitVec 64))
(declare-fun x64 () (_ BitVec 64))
(declare-fun yi64 () Bool)
(declare-fun xi64 () Bool)
(assert
 (let (($x721 (= y64 (_ bv0 64))))
(let (($x722 (and yi64 $x721)))
(let (($x717 (= x64 (_ bv0 64))))
(let (($x718 (and xi64 $x717)))
(let (($x744 (and $x718 $x722)))
(and $x744 (not (and (and xi64 yi64) (= (bvadd x64 y64) (_ bv0 64)))))))))))
(check-sat)

; 64:transfer:sub:1:1
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y64 () (_ BitVec 64))
(declare-fun x64 () (_ BitVec 64))
(declare-fun yi64 () Bool)
(declare-fun xi64 () Bool)
(assert
 (let (($x754 (not (and (and xi64 yi64) (= (bvsub x64 y64) (_ bv0 64))))))
(let (($x721 (= y64 (_ bv0 64))))
(let (($x722 (and yi64 $x721)))
(let (($x717 (= x64 (_ bv0 64))))
(let (($x718 (and xi64 $x717)))
(let (($x744 (and $x718 $x722)))
(and $x744 $x754))))))))
(check-sat)

; 64:transfer:mul:1:1
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y64 () (_ BitVec 64))
(declare-fun x64 () (_ BitVec 64))
(declare-fun yi64 () Bool)
(declare-fun xi64 () Bool)
(assert
 (let (($x759 (not (and (and xi64 yi64) (= (bvmul x64 y64) (_ bv0 64))))))
(let (($x721 (= y64 (_ bv0 64))))
(let (($x722 (and yi64 $x721)))
(let (($x717 (= x64 (_ bv0 64))))
(let (($x718 (and xi64 $x717)))
(let (($x744 (and $x718 $x722)))
(and $x744 $x759))))))))
(check-sat)

; 64:transfer:and:1:1
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y64 () (_ BitVec 64))
(declare-fun x64 () (_ BitVec 64))
(declare-fun yi64 () Bool)
(declare-fun xi64 () Bool)
(assert
 (let (($x764 (not (and (and xi64 yi64) (= (bvand x64 y64) (_ bv0 64))))))
(let (($x721 (= y64 (_ bv0 64))))
(let (($x722 (and yi64 $x721)))
(let (($x717 (= x64 (_ bv0 64))))
(let (($x718 (and xi64 $x717)))
(let (($x744 (and $x718 $x722)))
(and $x744 $x764))))))))
(check-sat)

; 64:transfer:xor:1:1
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y64 () (_ BitVec 64))
(declare-fun x64 () (_ BitVec 64))
(declare-fun yi64 () Bool)
(declare-fun xi64 () Bool)
(assert
 (let (($x769 (not (and (and xi64 yi64) (= (bvxor x64 y64) (_ bv0 64))))))
(let (($x721 (= y64 (_ bv0 64))))
(let (($x722 (and yi64 $x721)))
(let (($x717 (= x64 (_ bv0 64))))
(let (($x718 (and xi64 $x717)))
(let (($x744 (and $x718 $x722)))
(and $x744 $x769))))))))
(check-sat)

; 64:transfer:or:1:1
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y64 () (_ BitVec 64))
(declare-fun x64 () (_ BitVec 64))
(declare-fun yi64 () Bool)
(declare-fun xi64 () Bool)
(assert
 (let (($x721 (= y64 (_ bv0 64))))
(let (($x722 (and yi64 $x721)))
(let (($x717 (= x64 (_ bv0 64))))
(let (($x718 (and xi64 $x717)))
(let (($x744 (and $x718 $x722)))
(and $x744 (not (and (and xi64 yi64) (= (bvor x64 y64) (_ bv0 64)))))))))))
(check-sat)

; 64:join:1:2
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun xi64 () Bool)
(declare-fun x64 () (_ BitVec 64))
(assert
 (let (($x777 (not xi64)))
(let (($x724 (and xi64 (= x64 (_ bv1 64)))))
(let (($x718 (and xi64 (= x64 (_ bv0 64)))))
(let (($x776 (or $x718 $x724)))
(and $x776 $x777))))))
(check-sat)

; 64:transfer:add:1:2
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y64 () (_ BitVec 64))
(declare-fun x64 () (_ BitVec 64))
(declare-fun yi64 () Bool)
(declare-fun xi64 () Bool)
(assert
 (let (($x782 (not (and (and xi64 yi64) (= (bvadd x64 y64) (_ bv1 64))))))
(let (($x729 (= y64 (_ bv1 64))))
(let (($x730 (and yi64 $x729)))
(let (($x717 (= x64 (_ bv0 64))))
(let (($x718 (and xi64 $x717)))
(let (($x779 (and $x718 $x730)))
(and $x779 $x782))))))))
(check-sat)

; 64:transfer:sub:1:2
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun yi64 () Bool)
(declare-fun xi64 () Bool)
(declare-fun y64 () (_ BitVec 64))
(declare-fun x64 () (_ BitVec 64))
(assert
 (let (($x746 (and xi64 yi64)))
(let (($x784 (not $x746)))
(let (($x729 (= y64 (_ bv1 64))))
(let (($x730 (and yi64 $x729)))
(let (($x717 (= x64 (_ bv0 64))))
(let (($x718 (and xi64 $x717)))
(let (($x779 (and $x718 $x730)))
(and $x779 $x784)))))))))
(check-sat)

; 64:transfer:mul:1:2
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y64 () (_ BitVec 64))
(declare-fun x64 () (_ BitVec 64))
(declare-fun yi64 () Bool)
(declare-fun xi64 () Bool)
(assert
 (let (($x759 (not (and (and xi64 yi64) (= (bvmul x64 y64) (_ bv0 64))))))
(let (($x729 (= y64 (_ bv1 64))))
(let (($x730 (and yi64 $x729)))
(let (($x717 (= x64 (_ bv0 64))))
(let (($x718 (and xi64 $x717)))
(let (($x779 (and $x718 $x730)))
(and $x779 $x759))))))))
(check-sat)

; 64:transfer:and:1:2
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y64 () (_ BitVec 64))
(declare-fun x64 () (_ BitVec 64))
(declare-fun yi64 () Bool)
(declare-fun xi64 () Bool)
(assert
 (let (($x764 (not (and (and xi64 yi64) (= (bvand x64 y64) (_ bv0 64))))))
(let (($x729 (= y64 (_ bv1 64))))
(let (($x730 (and yi64 $x729)))
(let (($x717 (= x64 (_ bv0 64))))
(let (($x718 (and xi64 $x717)))
(let (($x779 (and $x718 $x730)))
(and $x779 $x764))))))))
(check-sat)

; 64:transfer:xor:1:2
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y64 () (_ BitVec 64))
(declare-fun x64 () (_ BitVec 64))
(declare-fun yi64 () Bool)
(declare-fun xi64 () Bool)
(assert
 (let (($x790 (not (and (and xi64 yi64) (= (bvxor x64 y64) (_ bv1 64))))))
(let (($x729 (= y64 (_ bv1 64))))
(let (($x730 (and yi64 $x729)))
(let (($x717 (= x64 (_ bv0 64))))
(let (($x718 (and xi64 $x717)))
(let (($x779 (and $x718 $x730)))
(and $x779 $x790))))))))
(check-sat)

; 64:transfer:or:1:2
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y64 () (_ BitVec 64))
(declare-fun x64 () (_ BitVec 64))
(declare-fun yi64 () Bool)
(declare-fun xi64 () Bool)
(assert
 (let (($x794 (not (and (and xi64 yi64) (= (bvor x64 y64) (_ bv1 64))))))
(let (($x729 (= y64 (_ bv1 64))))
(let (($x730 (and yi64 $x729)))
(let (($x717 (= x64 (_ bv0 64))))
(let (($x718 (and xi64 $x717)))
(let (($x779 (and $x718 $x730)))
(and $x779 $x794))))))))
(check-sat)

; 64:join:1:3
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun xi64 () Bool)
(declare-fun x64 () (_ BitVec 64))
(assert
 (let (($x777 (not xi64)))
(and (or (and xi64 (= x64 (_ bv0 64))) xi64) $x777)))
(check-sat)

; 64:transfer:add:1:3
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun yi64 () Bool)
(declare-fun xi64 () Bool)
(declare-fun x64 () (_ BitVec 64))
(assert
 (let (($x746 (and xi64 yi64)))
(let (($x784 (not $x746)))
(let (($x717 (= x64 (_ bv0 64))))
(let (($x718 (and xi64 $x717)))
(let (($x798 (and $x718 yi64)))
(and $x798 $x784)))))))
(check-sat)

; 64:transfer:sub:1:3
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun yi64 () Bool)
(declare-fun xi64 () Bool)
(declare-fun x64 () (_ BitVec 64))
(assert
 (let (($x746 (and xi64 yi64)))
(let (($x784 (not $x746)))
(let (($x717 (= x64 (_ bv0 64))))
(let (($x718 (and xi64 $x717)))
(let (($x798 (and $x718 yi64)))
(and $x798 $x784)))))))
(check-sat)

; 64:transfer:mul:1:3
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y64 () (_ BitVec 64))
(declare-fun x64 () (_ BitVec 64))
(declare-fun yi64 () Bool)
(declare-fun xi64 () Bool)
(assert
 (let (($x759 (not (and (and xi64 yi64) (= (bvmul x64 y64) (_ bv0 64))))))
(let (($x717 (= x64 (_ bv0 64))))
(let (($x718 (and xi64 $x717)))
(let (($x798 (and $x718 yi64)))
(and $x798 $x759))))))
(check-sat)

; 64:transfer:and:1:3
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y64 () (_ BitVec 64))
(declare-fun x64 () (_ BitVec 64))
(declare-fun yi64 () Bool)
(declare-fun xi64 () Bool)
(assert
 (let (($x764 (not (and (and xi64 yi64) (= (bvand x64 y64) (_ bv0 64))))))
(let (($x717 (= x64 (_ bv0 64))))
(let (($x718 (and xi64 $x717)))
(let (($x798 (and $x718 yi64)))
(and $x798 $x764))))))
(check-sat)

; 64:transfer:xor:1:3
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun yi64 () Bool)
(declare-fun xi64 () Bool)
(declare-fun x64 () (_ BitVec 64))
(assert
 (let (($x746 (and xi64 yi64)))
(let (($x784 (not $x746)))
(let (($x717 (= x64 (_ bv0 64))))
(let (($x718 (and xi64 $x717)))
(let (($x798 (and $x718 yi64)))
(and $x798 $x784)))))))
(check-sat)

; 64:transfer:or:1:3
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun yi64 () Bool)
(declare-fun xi64 () Bool)
(declare-fun x64 () (_ BitVec 64))
(assert
 (let (($x746 (and xi64 yi64)))
(let (($x784 (not $x746)))
(let (($x717 (= x64 (_ bv0 64))))
(let (($x718 (and xi64 $x717)))
(let (($x798 (and $x718 yi64)))
(and $x798 $x784)))))))
(check-sat)

; 64:same:add:1
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x64 () (_ BitVec 64))
(declare-fun xi64 () Bool)
(assert
 (let (($x717 (= x64 (_ bv0 64))))
(let (($x718 (and xi64 $x717)))
(and $x718 (not (and xi64 (= (bvadd x64 x64) (_ bv0 64))))))))
(check-sat)

; 64:same:sub:1
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x64 () (_ BitVec 64))
(declare-fun xi64 () Bool)
(assert
 (let (($x809 (not (and xi64 (= (bvsub x64 x64) (_ bv0 64))))))
(let (($x718 (and xi64 (= x64 (_ bv0 64)))))
(and $x718 $x809))))
(check-sat)

; 64:same:mul:1
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x64 () (_ BitVec 64))
(declare-fun xi64 () Bool)
(assert
 (let (($x814 (not (and xi64 (= (bvmul x64 x64) (_ bv0 64))))))
(let (($x717 (= x64 (_ bv0 64))))
(let (($x718 (and xi64 $x717)))
(and $x718 $x814)))))
(check-sat)

; 64:same:and:1
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x64 () (_ BitVec 64))
(declare-fun xi64 () Bool)
(assert
 (let (($x717 (= x64 (_ bv0 64))))
(let (($x718 (and xi64 $x717)))
(and $x718 (not (and xi64 (= (bvand x64 x64) (_ bv0 64))))))))
(check-sat)

; 64:same:xor:1
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x64 () (_ BitVec 64))
(declare-fun xi64 () Bool)
(assert
 (let (($x822 (not (and xi64 (= (bvxor x64 x64) (_ bv0 64))))))
(let (($x718 (and xi64 (= x64 (_ bv0 64)))))
(and $x718 $x822))))
(check-sat)

; 64:same:or:1
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x64 () (_ BitVec 64))
(declare-fun xi64 () Bool)
(assert
 (let (($x717 (= x64 (_ bv0 64))))
(let (($x718 (and xi64 $x717)))
(and $x718 (not (and xi64 (= (bvor x64 x64) (_ bv0 64))))))))
(check-sat)

; 64:join:2:0
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x64 () (_ BitVec 64))
(declare-fun xi64 () Bool)
(assert
 (let (($x46 (not true)))
(and (or (and xi64 (= x64 (_ bv1 64))) true) $x46)))
(check-sat)

; 64:transfer:add:2:0
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x64 () (_ BitVec 64))
(declare-fun xi64 () Bool)
(assert
 (let (($x46 (not true)))
(and (and (and xi64 (= x64 (_ bv1 64))) true) $x46)))
(check-sat)

; 64:transfer:sub:2:0
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x64 () (_ BitVec 64))
(declare-fun xi64 () Bool)
(assert
 (let (($x46 (not true)))
(and (and (and xi64 (= x64 (_ bv1 64))) true) $x46)))
(check-sat)

; 64:transfer:mul:2:0
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x64 () (_ BitVec 64))
(declare-fun xi64 () Bool)
(assert
 (let (($x46 (not true)))
(and (and (and xi64 (= x64 (_ bv1 64))) true) $x46)))
(check-sat)

; 64:transfer:and:2:0
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x64 () (_ BitVec 64))
(declare-fun xi64 () Bool)
(assert
 (let (($x46 (not true)))
(and (and (and xi64 (= x64 (_ bv1 64))) true) $x46)))
(check-sat)

; 64:transfer:xor:2:0
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x64 () (_ BitVec 64))
(declare-fun xi64 () Bool)
(assert
 (let (($x46 (not true)))
(and (and (and xi64 (= x64 (_ bv1 64))) true) $x46)))
(check-sat)

; 64:transfer:or:2:0
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x64 () (_ BitVec 64))
(declare-fun xi64 () Bool)
(assert
 (let (($x46 (not true)))
(and (and (and xi64 (= x64 (_ bv1 64))) true) $x46)))
(check-sat)

; 64:join:2:1
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun xi64 () Bool)
(declare-fun x64 () (_ BitVec 64))
(assert
 (let (($x777 (not xi64)))
(and (or (and xi64 (= x64 (_ bv1 64))) (and xi64 (= x64 (_ bv0 64)))) $x777)))
(check-sat)

; 64:transfer:add:2:1
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y64 () (_ BitVec 64))
(declare-fun x64 () (_ BitVec 64))
(declare-fun yi64 () Bool)
(declare-fun xi64 () Bool)
(assert
 (let (($x782 (not (and (and xi64 yi64) (= (bvadd x64 y64) (_ bv1 64))))))
(let (($x721 (= y64 (_ bv0 64))))
(let (($x722 (and yi64 $x721)))
(let (($x726 (= x64 (_ bv1 64))))
(let (($x724 (and xi64 $x726)))
(let (($x834 (and $x724 $x722)))
(and $x834 $x782))))))))
(check-sat)

; 64:transfer:sub:2:1
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y64 () (_ BitVec 64))
(declare-fun x64 () (_ BitVec 64))
(declare-fun yi64 () Bool)
(declare-fun xi64 () Bool)
(assert
 (let (($x721 (= y64 (_ bv0 64))))
(let (($x722 (and yi64 $x721)))
(let (($x726 (= x64 (_ bv1 64))))
(let (($x724 (and xi64 $x726)))
(let (($x834 (and $x724 $x722)))
(and $x834 (not (and (and xi64 yi64) (= (bvsub x64 y64) (_ bv1 64)))))))))))
(check-sat)

; 64:transfer:mul:2:1
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y64 () (_ BitVec 64))
(declare-fun x64 () (_ BitVec 64))
(declare-fun yi64 () Bool)
(declare-fun xi64 () Bool)
(assert
 (let (($x759 (not (and (and xi64 yi64) (= (bvmul x64 y64) (_ bv0 64))))))
(let (($x721 (= y64 (_ bv0 64))))
(let (($x722 (and yi64 $x721)))
(let (($x726 (= x64 (_ bv1 64))))
(let (($x724 (and xi64 $x726)))
(let (($x834 (and $x724 $x722)))
(and $x834 $x759))))))))
(check-sat)

; 64:transfer:and:2:1
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y64 () (_ BitVec 64))
(declare-fun x64 () (_ BitVec 64))
(declare-fun yi64 () Bool)
(declare-fun xi64 () Bool)
(assert
 (let (($x764 (not (and (and xi64 yi64) (= (bvand x64 y64) (_ bv0 64))))))
(let (($x721 (= y64 (_ bv0 64))))
(let (($x722 (and yi64 $x721)))
(let (($x726 (= x64 (_ bv1 64))))
(let (($x724 (and xi64 $x726)))
(let (($x834 (and $x724 $x722)))
(and $x834 $x764))))))))
(check-sat)

; 64:transfer:xor:2:1
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y64 () (_ BitVec 64))
(declare-fun x64 () (_ BitVec 64))
(declare-fun yi64 () Bool)
(declare-fun xi64 () Bool)
(assert
 (let (($x790 (not (and (and xi64 yi64) (= (bvxor x64 y64) (_ bv1 64))))))
(let (($x721 (= y64 (_ bv0 64))))
(let (($x722 (and yi64 $x721)))
(let (($x726 (= x64 (_ bv1 64))))
(let (($x724 (and xi64 $x726)))
(let (($x834 (and $x724 $x722)))
(and $x834 $x790))))))))
(check-sat)

; 64:transfer:or:2:1
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y64 () (_ BitVec 64))
(declare-fun x64 () (_ BitVec 64))
(declare-fun yi64 () Bool)
(declare-fun xi64 () Bool)
(assert
 (let (($x794 (not (and (and xi64 yi64) (= (bvor x64 y64) (_ bv1 64))))))
(let (($x721 (= y64 (_ bv0 64))))
(let (($x722 (and yi64 $x721)))
(let (($x726 (= x64 (_ bv1 64))))
(let (($x724 (and xi64 $x726)))
(let (($x834 (and $x724 $x722)))
(and $x834 $x794))))))))
(check-sat)

; 64:join:2:2
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x64 () (_ BitVec 64))
(declare-fun xi64 () Bool)
(assert
 (let (($x726 (= x64 (_ bv1 64))))
(let (($x724 (and xi64 $x726)))
(let (($x845 (not $x724)))
(and (or $x724 $x724) $x845)))))
(check-sat)

; 64:transfer:add:2:2
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun yi64 () Bool)
(declare-fun xi64 () Bool)
(declare-fun y64 () (_ BitVec 64))
(declare-fun x64 () (_ BitVec 64))
(assert
 (let (($x746 (and xi64 yi64)))
(let (($x784 (not $x746)))
(let (($x729 (= y64 (_ bv1 64))))
(let (($x730 (and yi64 $x729)))
(let (($x726 (= x64 (_ bv1 64))))
(let (($x724 (and xi64 $x726)))
(let (($x847 (and $x724 $x730)))
(and $x847 $x784)))))))))
(check-sat)

; 64:transfer:sub:2:2
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y64 () (_ BitVec 64))
(declare-fun x64 () (_ BitVec 64))
(declare-fun yi64 () Bool)
(declare-fun xi64 () Bool)
(assert
 (let (($x754 (not (and (and xi64 yi64) (= (bvsub x64 y64) (_ bv0 64))))))
(let (($x729 (= y64 (_ bv1 64))))
(let (($x730 (and yi64 $x729)))
(let (($x726 (= x64 (_ bv1 64))))
(let (($x724 (and xi64 $x726)))
(let (($x847 (and $x724 $x730)))
(and $x847 $x754))))))))
(check-sat)

; 64:transfer:mul:2:2
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y64 () (_ BitVec 64))
(declare-fun x64 () (_ BitVec 64))
(declare-fun yi64 () Bool)
(declare-fun xi64 () Bool)
(assert
 (let (($x729 (= y64 (_ bv1 64))))
(let (($x730 (and yi64 $x729)))
(let (($x726 (= x64 (_ bv1 64))))
(let (($x724 (and xi64 $x726)))
(let (($x847 (and $x724 $x730)))
(and $x847 (not (and (and xi64 yi64) (= (bvmul x64 y64) (_ bv1 64)))))))))))
(check-sat)

; 64:transfer:and:2:2
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y64 () (_ BitVec 64))
(declare-fun x64 () (_ BitVec 64))
(declare-fun yi64 () Bool)
(declare-fun xi64 () Bool)
(assert
 (let (($x729 (= y64 (_ bv1 64))))
(let (($x730 (and yi64 $x729)))
(let (($x726 (= x64 (_ bv1 64))))
(let (($x724 (and xi64 $x726)))
(let (($x847 (and $x724 $x730)))
(and $x847 (not (and (and xi64 yi64) (= (bvand x64 y64) (_ bv1 64)))))))))))
(check-sat)

; 64:transfer:xor:2:2
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y64 () (_ BitVec 64))
(declare-fun x64 () (_ BitVec 64))
(declare-fun yi64 () Bool)
(declare-fun xi64 () Bool)
(assert
 (let (($x769 (not (and (and xi64 yi64) (= (bvxor x64 y64) (_ bv0 64))))))
(let (($x729 (= y64 (_ bv1 64))))
(let (($x730 (and yi64 $x729)))
(let (($x726 (= x64 (_ bv1 64))))
(let (($x724 (and xi64 $x726)))
(let (($x847 (and $x724 $x730)))
(and $x847 $x769))))))))
(check-sat)

; 64:transfer:or:2:2
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y64 () (_ BitVec 64))
(declare-fun x64 () (_ BitVec 64))
(declare-fun yi64 () Bool)
(declare-fun xi64 () Bool)
(assert
 (let (($x794 (not (and (and xi64 yi64) (= (bvor x64 y64) (_ bv1 64))))))
(let (($x729 (= y64 (_ bv1 64))))
(let (($x730 (and yi64 $x729)))
(let (($x726 (= x64 (_ bv1 64))))
(let (($x724 (and xi64 $x726)))
(let (($x847 (and $x724 $x730)))
(and $x847 $x794))))))))
(check-sat)

; 64:join:2:3
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun xi64 () Bool)
(declare-fun x64 () (_ BitVec 64))
(assert
 (let (($x777 (not xi64)))
(and (or (and xi64 (= x64 (_ bv1 64))) xi64) $x777)))
(check-sat)

; 64:transfer:add:2:3
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun yi64 () Bool)
(declare-fun xi64 () Bool)
(declare-fun x64 () (_ BitVec 64))
(assert
 (let (($x746 (and xi64 yi64)))
(let (($x784 (not $x746)))
(and (and (and xi64 (= x64 (_ bv1 64))) yi64) $x784))))
(check-sat)

; 64:transfer:sub:2:3
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun yi64 () Bool)
(declare-fun xi64 () Bool)
(declare-fun x64 () (_ BitVec 64))
(assert
 (let (($x746 (and xi64 yi64)))
(let (($x784 (not $x746)))
(and (and (and xi64 (= x64 (_ bv1 64))) yi64) $x784))))
(check-sat)

; 64:transfer:mul:2:3
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun yi64 () Bool)
(declare-fun xi64 () Bool)
(declare-fun x64 () (_ BitVec 64))
(assert
 (let (($x746 (and xi64 yi64)))
(let (($x784 (not $x746)))
(and (and (and xi64 (= x64 (_ bv1 64))) yi64) $x784))))
(check-sat)

; 64:transfer:and:2:3
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun yi64 () Bool)
(declare-fun xi64 () Bool)
(declare-fun x64 () (_ BitVec 64))
(assert
 (let (($x746 (and xi64 yi64)))
(let (($x784 (not $x746)))
(and (and (and xi64 (= x64 (_ bv1 64))) yi64) $x784))))
(check-sat)

; 64:transfer:xor:2:3
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun yi64 () Bool)
(declare-fun xi64 () Bool)
(declare-fun x64 () (_ BitVec 64))
(assert
 (let (($x746 (and xi64 yi64)))
(let (($x784 (not $x746)))
(and (and (and xi64 (= x64 (_ bv1 64))) yi64) $x784))))
(check-sat)

; 64:transfer:or:2:3
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun yi64 () Bool)
(declare-fun xi64 () Bool)
(declare-fun x64 () (_ BitVec 64))
(assert
 (let (($x746 (and xi64 yi64)))
(let (($x784 (not $x746)))
(and (and (and xi64 (= x64 (_ bv1 64))) yi64) $x784))))
(check-sat)

; 64:same:add:2
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun xi64 () Bool)
(declare-fun x64 () (_ BitVec 64))
(assert
 (let (($x777 (not xi64)))
(let (($x724 (and xi64 (= x64 (_ bv1 64)))))
(and $x724 $x777))))
(check-sat)

; 64:same:sub:2
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x64 () (_ BitVec 64))
(declare-fun xi64 () Bool)
(assert
 (let (($x809 (not (and xi64 (= (bvsub x64 x64) (_ bv0 64))))))
(let (($x724 (and xi64 (= x64 (_ bv1 64)))))
(and $x724 $x809))))
(check-sat)

; 64:same:mul:2
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x64 () (_ BitVec 64))
(declare-fun xi64 () Bool)
(assert
 (let (($x868 (not (and xi64 (= (bvmul x64 x64) (_ bv1 64))))))
(let (($x726 (= x64 (_ bv1 64))))
(let (($x724 (and xi64 $x726)))
(and $x724 $x868)))))
(check-sat)

; 64:same:and:2
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x64 () (_ BitVec 64))
(declare-fun xi64 () Bool)
(assert
 (let (($x726 (= x64 (_ bv1 64))))
(let (($x724 (and xi64 $x726)))
(and $x724 (not (and xi64 (= (bvand x64 x64) (_ bv1 64))))))))
(check-sat)

; 64:same:xor:2
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x64 () (_ BitVec 64))
(declare-fun xi64 () Bool)
(assert
 (let (($x822 (not (and xi64 (= (bvxor x64 x64) (_ bv0 64))))))
(let (($x724 (and xi64 (= x64 (_ bv1 64)))))
(and $x724 $x822))))
(check-sat)

; 64:same:or:2
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x64 () (_ BitVec 64))
(declare-fun xi64 () Bool)
(assert
 (let (($x726 (= x64 (_ bv1 64))))
(let (($x724 (and xi64 $x726)))
(and $x724 (not (and xi64 (= (bvor x64 x64) (_ bv1 64))))))))
(check-sat)

; 64:join:3:0
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun xi64 () Bool)
(assert
 (let (($x46 (not true)))
(and (or xi64 true) $x46)))
(check-sat)

; 64:transfer:add:3:0
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun xi64 () Bool)
(assert
 (let (($x46 (not true)))
(and (and xi64 true) $x46)))
(check-sat)

; 64:transfer:sub:3:0
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun xi64 () Bool)
(assert
 (let (($x46 (not true)))
(and (and xi64 true) $x46)))
(check-sat)

; 64:transfer:mul:3:0
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun xi64 () Bool)
(assert
 (let (($x46 (not true)))
(and (and xi64 true) $x46)))
(check-sat)

; 64:transfer:and:3:0
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun xi64 () Bool)
(assert
 (let (($x46 (not true)))
(and (and xi64 true) $x46)))
(check-sat)

; 64:transfer:xor:3:0
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun xi64 () Bool)
(assert
 (let (($x46 (not true)))
(and (and xi64 true) $x46)))
(check-sat)

; 64:transfer:or:3:0
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun xi64 () Bool)
(assert
 (let (($x46 (not true)))
(and (and xi64 true) $x46)))
(check-sat)

; 64:join:3:1
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun xi64 () Bool)
(declare-fun x64 () (_ BitVec 64))
(assert
 (let (($x777 (not xi64)))
(let (($x718 (and xi64 (= x64 (_ bv0 64)))))
(let (($x883 (or xi64 $x718)))
(and $x883 $x777)))))
(check-sat)

; 64:transfer:add:3:1
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun yi64 () Bool)
(declare-fun xi64 () Bool)
(declare-fun y64 () (_ BitVec 64))
(assert
 (let (($x746 (and xi64 yi64)))
(let (($x784 (not $x746)))
(let (($x721 (= y64 (_ bv0 64))))
(let (($x722 (and yi64 $x721)))
(let (($x885 (and xi64 $x722)))
(and $x885 $x784)))))))
(check-sat)

; 64:transfer:sub:3:1
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun yi64 () Bool)
(declare-fun xi64 () Bool)
(declare-fun y64 () (_ BitVec 64))
(assert
 (let (($x746 (and xi64 yi64)))
(let (($x784 (not $x746)))
(let (($x721 (= y64 (_ bv0 64))))
(let (($x722 (and yi64 $x721)))
(let (($x885 (and xi64 $x722)))
(and $x885 $x784)))))))
(check-sat)

; 64:transfer:mul:3:1
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y64 () (_ BitVec 64))
(declare-fun x64 () (_ BitVec 64))
(declare-fun yi64 () Bool)
(declare-fun xi64 () Bool)
(assert
 (let (($x759 (not (and (and xi64 yi64) (= (bvmul x64 y64) (_ bv0 64))))))
(let (($x721 (= y64 (_ bv0 64))))
(let (($x722 (and yi64 $x721)))
(let (($x885 (and xi64 $x722)))
(and $x885 $x759))))))
(check-sat)

; 64:transfer:and:3:1
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun y64 () (_ BitVec 64))
(declare-fun x64 () (_ BitVec 64))
(declare-fun yi64 () Bool)
(declare-fun xi64 () Bool)
(assert
 (let (($x764 (not (and (and xi64 yi64) (= (bvand x64 y64) (_ bv0 64))))))
(let (($x721 (= y64 (_ bv0 64))))
(let (($x722 (and yi64 $x721)))
(let (($x885 (and xi64 $x722)))
(and $x885 $x764))))))
(check-sat)

; 64:transfer:xor:3:1
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun yi64 () Bool)
(declare-fun xi64 () Bool)
(declare-fun y64 () (_ BitVec 64))
(assert
 (let (($x746 (and xi64 yi64)))
(let (($x784 (not $x746)))
(let (($x721 (= y64 (_ bv0 64))))
(let (($x722 (and yi64 $x721)))
(let (($x885 (and xi64 $x722)))
(and $x885 $x784)))))))
(check-sat)

; 64:transfer:or:3:1
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun yi64 () Bool)
(declare-fun xi64 () Bool)
(declare-fun y64 () (_ BitVec 64))
(assert
 (let (($x746 (and xi64 yi64)))
(let (($x784 (not $x746)))
(let (($x721 (= y64 (_ bv0 64))))
(let (($x722 (and yi64 $x721)))
(let (($x885 (and xi64 $x722)))
(and $x885 $x784)))))))
(check-sat)

; 64:join:3:2
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun xi64 () Bool)
(declare-fun x64 () (_ BitVec 64))
(assert
 (let (($x777 (not xi64)))
(let (($x724 (and xi64 (= x64 (_ bv1 64)))))
(let (($x889 (or xi64 $x724)))
(and $x889 $x777)))))
(check-sat)

; 64:transfer:add:3:2
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun yi64 () Bool)
(declare-fun xi64 () Bool)
(declare-fun y64 () (_ BitVec 64))
(assert
 (let (($x746 (and xi64 yi64)))
(let (($x784 (not $x746)))
(and (and xi64 (and yi64 (= y64 (_ bv1 64)))) $x784))))
(check-sat)

; 64:transfer:sub:3:2
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun yi64 () Bool)
(declare-fun xi64 () Bool)
(declare-fun y64 () (_ BitVec 64))
(assert
 (let (($x746 (and xi64 yi64)))
(let (($x784 (not $x746)))
(and (and xi64 (and yi64 (= y64 (_ bv1 64)))) $x784))))
(check-sat)

; 64:transfer:mul:3:2
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun yi64 () Bool)
(declare-fun xi64 () Bool)
(declare-fun y64 () (_ BitVec 64))
(assert
 (let (($x746 (and xi64 yi64)))
(let (($x784 (not $x746)))
(and (and xi64 (and yi64 (= y64 (_ bv1 64)))) $x784))))
(check-sat)

; 64:transfer:and:3:2
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun yi64 () Bool)
(declare-fun xi64 () Bool)
(declare-fun y64 () (_ BitVec 64))
(assert
 (let (($x746 (and xi64 yi64)))
(let (($x784 (not $x746)))
(and (and xi64 (and yi64 (= y64 (_ bv1 64)))) $x784))))
(check-sat)

; 64:transfer:xor:3:2
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun yi64 () Bool)
(declare-fun xi64 () Bool)
(declare-fun y64 () (_ BitVec 64))
(assert
 (let (($x746 (and xi64 yi64)))
(let (($x784 (not $x746)))
(and (and xi64 (and yi64 (= y64 (_ bv1 64)))) $x784))))
(check-sat)

; 64:transfer:or:3:2
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun yi64 () Bool)
(declare-fun xi64 () Bool)
(declare-fun y64 () (_ BitVec 64))
(assert
 (let (($x746 (and xi64 yi64)))
(let (($x784 (not $x746)))
(and (and xi64 (and yi64 (= y64 (_ bv1 64)))) $x784))))
(check-sat)

; 64:join:3:3
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun xi64 () Bool)
(assert
 (let (($x777 (not xi64)))
(and (or xi64 xi64) $x777)))
(check-sat)

; 64:transfer:add:3:3
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun yi64 () Bool)
(declare-fun xi64 () Bool)
(assert
 (let (($x746 (and xi64 yi64)))
(let (($x784 (not $x746)))
(and $x746 $x784))))
(check-sat)

; 64:transfer:sub:3:3
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun yi64 () Bool)
(declare-fun xi64 () Bool)
(assert
 (let (($x746 (and xi64 yi64)))
(let (($x784 (not $x746)))
(and $x746 $x784))))
(check-sat)

; 64:transfer:mul:3:3
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun yi64 () Bool)
(declare-fun xi64 () Bool)
(assert
 (let (($x746 (and xi64 yi64)))
(let (($x784 (not $x746)))
(and $x746 $x784))))
(check-sat)

; 64:transfer:and:3:3
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun yi64 () Bool)
(declare-fun xi64 () Bool)
(assert
 (let (($x746 (and xi64 yi64)))
(let (($x784 (not $x746)))
(and $x746 $x784))))
(check-sat)

; 64:transfer:xor:3:3
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun yi64 () Bool)
(declare-fun xi64 () Bool)
(assert
 (let (($x746 (and xi64 yi64)))
(let (($x784 (not $x746)))
(and $x746 $x784))))
(check-sat)

; 64:transfer:or:3:3
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun yi64 () Bool)
(declare-fun xi64 () Bool)
(assert
 (let (($x746 (and xi64 yi64)))
(let (($x784 (not $x746)))
(and $x746 $x784))))
(check-sat)

; 64:same:add:3
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun xi64 () Bool)
(assert
 (let (($x777 (not xi64)))
(and xi64 $x777)))
(check-sat)

; 64:same:sub:3
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x64 () (_ BitVec 64))
(declare-fun xi64 () Bool)
(assert
 (let (($x809 (not (and xi64 (= (bvsub x64 x64) (_ bv0 64))))))
(and xi64 $x809)))
(check-sat)

; 64:same:mul:3
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun xi64 () Bool)
(assert
 (let (($x777 (not xi64)))
(and xi64 $x777)))
(check-sat)

; 64:same:and:3
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun xi64 () Bool)
(assert
 (let (($x777 (not xi64)))
(and xi64 $x777)))
(check-sat)

; 64:same:xor:3
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun x64 () (_ BitVec 64))
(declare-fun xi64 () Bool)
(assert
 (let (($x822 (not (and xi64 (= (bvxor x64 x64) (_ bv0 64))))))
(and xi64 $x822)))
(check-sat)

; 64:same:or:3
(reset)
; benchmark generated from python API
(set-info :status unknown)
(declare-fun xi64 () Bool)
(assert
 (let (($x777 (not xi64)))
(and xi64 $x777)))
(check-sat)
