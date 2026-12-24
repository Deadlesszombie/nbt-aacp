// SPDX-License-Identifier: GPL-3.0-only
// Copyright (C) 2026 Valentin Radu
//
// coding_row.hpp - one row of BMW's coding table in HmiMain3D (L6Coding.cpp, sCODING_FEATURES): one value of a parameter,
// where it sits in the car's coding, and the coded bytes HmiMain3D has read for it. The same 36 bytes in every version
// looked at (3D1007, 3D1307, 3D1309, 3D1407). For aa_entry_plugin.cpp; host test test_coding_row_host.cpp.
#ifndef NBT_CODING_ROW_HPP
#define NBT_CODING_ROW_HPP

struct CodingRow {
    unsigned int zero, param;              // param: the parameter's name (CAMERA_SYSTEM)
    unsigned short block, first, last, offset;
    unsigned char mask, value;
    unsigned short pad;
    unsigned int id, name, data;           // name: the value's name (va_CAMERA_SYSTEM_none); data: the block as coded
    unsigned short len, pad2;
};

// 1 the car is coded so, 0 it is not, -1 the coding was not read (as CVACoding::isCodingFeature works it out)
inline int codingRow(const CodingRow& r,const unsigned char* data){
    const unsigned at=(unsigned)r.offset+r.first;
    if(!r.mask||!data||at>=r.len)return -1;
    unsigned m=r.mask,v=data[at];
    while(!(m&1)){m>>=1;v>>=1;}
    return (v&m)==r.value;
}

#endif
