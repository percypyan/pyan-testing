//
//  UITestsMock.swift
//  PyanTesting
//
//  Created by Perceval Archimbaud on 03/12/2025.
//

#if DEBUG

import Foundation

/// A mock service whose behavior can be configured through environment variables.
///
/// Conform your mock implementation to this protocol by implementing
/// ``fromEnvironment()`` to parse the configuration carried by the process
/// environment into a fully configured mock instance.
public protocol UITestsMock {
	/// The identifier type that maps this mock to its environment variable.
	associatedtype MockID: UITestsMockIdentifier

	/// The identifier for this mock, used to derive the environment key.
    static var id: MockID { get }

	/// Creates a configured mock instance by reading the current process environment.
    static func fromEnvironment() -> Self
}

public extension UITestsMock {
	/// Returns a ``MockConfig`` parsed from the environment variable associated with ``id``.
    static func environmentConfig() -> MockConfig { MockConfig(for: id) }
}

#endif
