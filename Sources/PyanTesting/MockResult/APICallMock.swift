//
//  APICallMock.swift
//  PyanTesting
//
//  Created by Perceval Archimbaud on 12/11/2025.
//

#if DEBUG

import Foundation

/// Wraps an API call result (success or failure) with an optional simulated network delay.
public typealias APICallMock<ResponseData> = AsyncThrowableMethodResult<ResponseData>

#endif
