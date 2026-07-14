enum ToolRegistryValidation {
    static func validateToolID(_ value: String) throws {
        let bytes = value.utf8
        guard !bytes.isEmpty, bytes.count <= ToolRegistryLimits.maximumToolIDLength else {
            throw ToolRegistryError.make(
                .invalidToolID,
                field: .toolID,
                limit: ToolRegistryLimits.maximumToolIDLength
            )
        }
        guard bytes.allSatisfy({ $0 < 0x80 }) else {
            throw ToolRegistryError.make(.invalidToolID, field: .toolID)
        }

        let segments = value.split(separator: ".", omittingEmptySubsequences: false)
        guard (2...ToolRegistryLimits.maximumToolIDSegments).contains(segments.count) else {
            throw ToolRegistryError.make(
                .invalidToolID,
                field: .toolID,
                limit: ToolRegistryLimits.maximumToolIDSegments
            )
        }

        for segment in segments {
            let segmentBytes = segment.utf8
            guard
                !segmentBytes.isEmpty,
                segmentBytes.count <= ToolRegistryLimits.maximumToolIDSegmentLength,
                let first = segmentBytes.first,
                let last = segmentBytes.last,
                isLowercaseASCIIAlphanumeric(first),
                isLowercaseASCIIAlphanumeric(last),
                segmentBytes.allSatisfy({ isLowercaseASCIIAlphanumeric($0) || $0 == 0x2D })
            else {
                throw ToolRegistryError.make(
                    .invalidToolID,
                    field: .toolID,
                    limit: ToolRegistryLimits.maximumToolIDSegmentLength
                )
            }
        }
    }

    static func validatePositiveGeneration(
        _ value: String,
        invalidReason: ToolRegistryFailureReason,
        field: ToolRegistryField
    ) throws -> UInt64 {
        let bytes = value.utf8
        guard
            !bytes.isEmpty,
            bytes.count <= ToolRegistryLimits.maximumVersionLength,
            let first = bytes.first,
            first >= 0x31,
            first <= 0x39,
            bytes.allSatisfy({ $0 >= 0x30 && $0 <= 0x39 }),
            let generation = UInt64(value),
            generation > 0,
            String(generation) == value
        else {
            throw ToolRegistryError.make(
                invalidReason,
                field: field,
                limit: ToolRegistryLimits.maximumVersionLength
            )
        }
        return generation
    }

    static func validateOpaqueIdentifier(
        _ value: String,
        invalidReason: ToolRegistryFailureReason,
        field: ToolRegistryField
    ) throws {
        let bytes = value.utf8
        guard
            !bytes.isEmpty,
            bytes.count <= ToolRegistryLimits.maximumOpaqueIdentifierLength,
            let first = bytes.first,
            let last = bytes.last,
            isLowercaseASCIIAlphanumeric(first),
            isLowercaseASCIIAlphanumeric(last),
            bytes.allSatisfy({ isLowercaseASCIIAlphanumeric($0) || $0 == 0x2D })
        else {
            throw ToolRegistryError.make(
                invalidReason,
                field: field,
                limit: ToolRegistryLimits.maximumOpaqueIdentifierLength
            )
        }
    }

    static func validateDocumentationReference(_ value: String) throws {
        let bytes = value.utf8
        guard
            !bytes.isEmpty,
            bytes.count <= ToolRegistryLimits.maximumDocumentationReferenceLength,
            let first = bytes.first,
            let last = bytes.last,
            isLowercaseASCIIAlphanumeric(first),
            isLowercaseASCIIAlphanumeric(last),
            bytes.allSatisfy({
                isLowercaseASCIIAlphanumeric($0) || $0 == 0x2D || $0 == 0x2E
            })
        else {
            throw ToolRegistryError.make(
                .metadataViolation,
                field: .documentationReference,
                limit: ToolRegistryLimits.maximumDocumentationReferenceLength
            )
        }
    }

    static func validateDisplayText(
        _ value: String,
        field: ToolRegistryField,
        maximumLength: Int
    ) throws {
        let bytes = value.utf8
        guard
            !bytes.isEmpty,
            bytes.count <= maximumLength,
            let first = bytes.first,
            let last = bytes.last,
            first != 0x20,
            last != 0x20,
            bytes.allSatisfy({ $0 >= 0x20 && $0 <= 0x7E })
        else {
            throw ToolRegistryError.make(
                .metadataViolation,
                field: field,
                limit: maximumLength
            )
        }
    }

    private static func isLowercaseASCIIAlphanumeric(_ byte: UInt8) -> Bool {
        (byte >= 0x61 && byte <= 0x7A) || (byte >= 0x30 && byte <= 0x39)
    }
}
