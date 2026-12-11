package bti.pds.dinner.insights.domain;

import java.time.LocalDate;

public record QuarantineAlert(
        Long stockItemId,
        Long lotId,
        LocalDate expiresAt,
        int quantity,
        boolean alreadyExpired,
        String sanitaryGuidance
) implements InventoryAction {
}