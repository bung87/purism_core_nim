/*
 * purismcore_nim.h - C header for Nim `importc` bindings.
 *
 * Nim represents C `const T *` / `const T **` returns as `ptr UncheckedArray[T]`,
 * which maps to non-const pointers in generated C (`T *` / `T **`).
 * Assigning `const char **` to `char **` is an incompatible-pointer-types
 * error on GCC 14+ (and clang with -Werror). These function-like macros wrap
 * the real calls in an explicit C-style cast to the non-const pointer type
 * (valid in both C and C++). Self-reference inside a macro replacement is not
 * re-expanded, so each macro still calls the real function.
 *
 * SPDX-License-Identifier: MIT
 */
#ifndef PURISM_CORE_NIM_H
#define PURISM_CORE_NIM_H

#include "PurismCoreBundle.h"

#define csmGetExtendedVersionString() ((char *)csmGetExtendedVersionString())
#define csmGetErrorString(e) ((char *)csmGetErrorString(e))

#define csmGetParameterIds(m) ((char **)csmGetParameterIds(m))
#define csmGetParameterTypes(m) ((csmParameterType *)csmGetParameterTypes(m))
#define csmGetParameterMinimumValues(m) ((float *)csmGetParameterMinimumValues(m))
#define csmGetParameterMaximumValues(m) ((float *)csmGetParameterMaximumValues(m))
#define csmGetParameterDefaultValues(m) ((float *)csmGetParameterDefaultValues(m))
#define csmGetParameterKeyCounts(m) ((int *)csmGetParameterKeyCounts(m))
#define csmGetParameterKeyValues(m) ((float **)csmGetParameterKeyValues(m))

#define csmGetPartIds(m) ((char **)csmGetPartIds(m))
#define csmGetPartParentPartIndices(m) ((int *)csmGetPartParentPartIndices(m))

#define csmGetDrawableIds(m) ((char **)csmGetDrawableIds(m))
#define csmGetDrawableConstantFlags(m) ((csmFlags *)csmGetDrawableConstantFlags(m))
#define csmGetDrawableDynamicFlags(m) ((csmFlags *)csmGetDrawableDynamicFlags(m))
#define csmGetDrawableTextureIndices(m) ((int *)csmGetDrawableTextureIndices(m))
#define csmGetDrawableDrawOrders(m) ((int *)csmGetDrawableDrawOrders(m))
#define csmGetDrawableOpacities(m) ((float *)csmGetDrawableOpacities(m))
#define csmGetDrawableMaskCounts(m) ((int *)csmGetDrawableMaskCounts(m))
#define csmGetDrawableMasks(m) ((int **)csmGetDrawableMasks(m))
#define csmGetDrawableVertexCounts(m) ((int *)csmGetDrawableVertexCounts(m))
#define csmGetDrawableVertexPositions(m) ((csmVector2 **)csmGetDrawableVertexPositions(m))
#define csmGetDrawableVertexUvs(m) ((csmVector2 **)csmGetDrawableVertexUvs(m))
#define csmGetDrawableIndexCounts(m) ((int *)csmGetDrawableIndexCounts(m))
#define csmGetDrawableIndices(m) ((unsigned short **)csmGetDrawableIndices(m))
#define csmGetDrawableMultiplyColors(m) ((csmVector4 *)csmGetDrawableMultiplyColors(m))
#define csmGetDrawableScreenColors(m) ((csmVector4 *)csmGetDrawableScreenColors(m))
#define csmGetDrawableParentPartIndices(m) ((int *)csmGetDrawableParentPartIndices(m))

#if PSM_COMPAT_VERSION >= 0x06000000L
#define csmGetParameterRepeats(m) ((int *)csmGetParameterRepeats(m))
#define csmGetPartOffscreenIndices(m) ((int *)csmGetPartOffscreenIndices(m))
#define csmGetDrawableBlendModes(m) ((int *)csmGetDrawableBlendModes(m))
#define csmGetRenderOrders(m) ((int *)csmGetRenderOrders(m))
#define csmGetOffscreenBlendModes(m) ((int *)csmGetOffscreenBlendModes(m))
#define csmGetOffscreenOpacities(m) ((float *)csmGetOffscreenOpacities(m))
#define csmGetOffscreenOwnerIndices(m) ((int *)csmGetOffscreenOwnerIndices(m))
#define csmGetOffscreenMultiplyColors(m) ((csmVector4 *)csmGetOffscreenMultiplyColors(m))
#define csmGetOffscreenScreenColors(m) ((csmVector4 *)csmGetOffscreenScreenColors(m))
#define csmGetOffscreenMaskCounts(m) ((int *)csmGetOffscreenMaskCounts(m))
#define csmGetOffscreenMasks(m) ((int **)csmGetOffscreenMasks(m))
#define csmGetOffscreenConstantFlags(m) ((csmFlags *)csmGetOffscreenConstantFlags(m))
#else
#define csmGetDrawableRenderOrders(m) ((int *)csmGetDrawableRenderOrders(m))
#endif

#endif /* PURISM_CORE_NIM_H */
