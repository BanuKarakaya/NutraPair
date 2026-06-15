import Foundation
import HealthKit

struct HealthSnapshot {
    var steps: Double = 0
    var activeEnergy: Double = 0
    var water: Double = 0

    let goalSteps: Double = 10_000
    let goalEnergy: Double = 500
    let goalWater: Double = 2.0
}

final class HealthKitService {
    static let shared = HealthKitService()
    private let store = HKHealthStore()

    static var isAvailable: Bool { HKHealthStore.isHealthDataAvailable() }

    private var readTypes: Set<HKObjectType> {
        var types = Set<HKObjectType>()
        if let steps = HKObjectType.quantityType(forIdentifier: .stepCount) { types.insert(steps) }
        if let energy = HKObjectType.quantityType(forIdentifier: .activeEnergyBurned) { types.insert(energy) }
        if let water = HKObjectType.quantityType(forIdentifier: .dietaryWater) { types.insert(water) }
        return types
    }

    /// Idempotent: iOS only shows the system sheet on the first call. Subsequent calls return immediately.
    func requestAuthorization() async throws {
        guard Self.isAvailable else { return }
        try await store.requestAuthorization(toShare: [], read: readTypes)
    }

    /// Reads today's totals for steps, active energy, and water. Concurrent queries.
    /// Returns zeros for any metric the user has not granted or has no data for.
    func fetchTodaySnapshot() async throws -> HealthSnapshot {
        guard Self.isAvailable else { return HealthSnapshot() }

        let calendar = Calendar.current
        let startOfDay = calendar.startOfDay(for: Date())
        let now = Date()
        let predicate = HKQuery.predicateForSamples(withStart: startOfDay, end: now, options: .strictStartDate)

        async let steps  = sum(quantityIdentifier: .stepCount,           unit: .count(),                       predicate: predicate)
        async let energy = sum(quantityIdentifier: .activeEnergyBurned,  unit: .kilocalorie(),                 predicate: predicate)
        async let water  = sum(quantityIdentifier: .dietaryWater,        unit: .literUnit(with: .none),        predicate: predicate)

        return HealthSnapshot(
            steps: (try? await steps) ?? 0,
            activeEnergy: (try? await energy) ?? 0,
            water: (try? await water) ?? 0
        )
    }

    private func sum(quantityIdentifier id: HKQuantityTypeIdentifier,
                     unit: HKUnit,
                     predicate: NSPredicate) async throws -> Double {
        guard let type = HKObjectType.quantityType(forIdentifier: id) else { return 0 }
        return try await withCheckedThrowingContinuation { continuation in
            let query = HKStatisticsQuery(
                quantityType: type,
                quantitySamplePredicate: predicate,
                options: .cumulativeSum
            ) { _, result, error in
                if let error {
                    continuation.resume(throwing: error)
                    return
                }
                let value = result?.sumQuantity()?.doubleValue(for: unit) ?? 0
                continuation.resume(returning: value)
            }
            store.execute(query)
        }
    }
}
