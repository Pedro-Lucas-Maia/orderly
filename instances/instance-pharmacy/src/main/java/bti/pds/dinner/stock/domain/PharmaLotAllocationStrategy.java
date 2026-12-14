package bti.pds.dinner.stock.domain;

import bti.pds.dinner.stock.domain.exception.InsufficientStockException;
import org.springframework.stereotype.Component;

import java.time.LocalDate;
import java.util.Comparator;
import java.util.List;
import java.util.Objects;

@Component
public class PharmaLotAllocationStrategy implements LotAllocationStrategy {

    static final int TREATMENT_MARGIN_DAYS = 30;

    @Override
    public boolean requiresExpiryDate() {
        return true;
    }

    @Override
    public List<LotAllocation> allocate(List<StockLot> availableLots, int requiredQuantity, LocalDate referenceDate) {
        Objects.requireNonNull(availableLots, "Available lots are required");
        Objects.requireNonNull(referenceDate, "Reference date is required");
        if (requiredQuantity <= 0) {
            throw new IllegalArgumentException("Quantity must be greater than 0");
        }

        LocalDate minimumValidExpiry = referenceDate.plusDays(TREATMENT_MARGIN_DAYS);

        StockLot selectedLot = availableLots.stream()
                .filter(lot -> lot.getExpiresAt() != null)
                .filter(lot -> lot.getExpiresAt().isAfter(minimumValidExpiry))
                .filter(lot -> lot.getQuantity() >= requiredQuantity)
                .min(Comparator
                        .comparing(StockLot::getExpiresAt)
                        .thenComparing(lot -> lot.getId().value()))
                .orElseThrow(() -> new InsufficientStockException(
                        "No single eligible stock lot with expiry after " + minimumValidExpiry
                                + " to allocate quantity: " + requiredQuantity
                ));

        return List.of(new LotAllocation(selectedLot.getId(), requiredQuantity));
    }
}
