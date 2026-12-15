//////////////////////////////////////////////////////////////////////////
// This file is protected by the GPL. To find out more read licence.txt
// that accompanies this file.
//////////////////////////////////////////////////////////////////////////
// History (to find out the exact history read randgen.doc):
//  File originally made by Thomas Voigt
//  (Not modified since then)
//////////////////////////////////////////////////////////////////////////

#ifndef STDTYP_H
#define STDTYP_H

#define  AND   &&
#define  OR    ||
#define  EQ    ==
#define  NEQ   !=
#define  GT    >
#define  GE    >=
#define  LT     <
#define  LE    =<

typedef   signed char    Byte;
typedef   signed char    Int8;
typedef   unsigned char  UByte;
typedef   unsigned char  Uns8;
typedef   short          Int16;
typedef   unsigned short Uns16;
#ifndef __alpha
typedef   long           Int32;
typedef   unsigned long  Uns32;
#else
typedef   int            Int32;
typedef   unsigned int   Uns32;
#endif

typedef   enum {False, True} Boolean;

#endif /* STDTYP_H */

