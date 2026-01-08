import Foundation

actor Box<T: Sendable> {
    private(set) var val: T?
    
    func setVal(_ v: T?) {
        val = v
    }
}
