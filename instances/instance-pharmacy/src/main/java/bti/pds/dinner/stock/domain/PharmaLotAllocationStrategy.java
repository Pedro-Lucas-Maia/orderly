package bti.pds.dinner.stock.domain;

import bti.pds.dinner.stock.domain.exception.InsufficientStockException;
import bti.pds.dinner.stock.domain.exception.LotAllocationPolicyException;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Component;

import java.time.LocalDate;
import java.util.Comparator;
import java.util.List;
import java.util.Objects;

@Component
public class PharmaLotAllocationStrategy implements LotAllocationStrategy {

    private final int treatmentMarginDays;

    public PharmaLotAllocationStrategy() {
        this(30);
    }

    @Autowired
    public PharmaLotAllocationStrategy(
            @Value("${app.pharma.stock.treatment-margin-days:30}") int treatmentMarginDays
    ) {
        if (treatmentMarginDays < 0) {
            throw new IllegalArgumentException("Treatment margin days must not be negative");
        }
        this.treatmentMarginDays = treatmentMarginDays;
    }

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

        int totalAvailable = availableLots.stream()
                .mapToInt(StockLot::getQuantity)
                .sum();
        if (totalAvailable < requiredQuantity) {
            throw new InsufficientStockException("Insufficient stock lots to allocate quantity: " + requiredQuantity);
        }

        LocalDate minimumValidExpiry = referenceDate.plusDays(treatmentMarginDays);

        StockLot selectedLot = availableLots.stream()
                .filter(lot -> lot.getExpiresAt() != null)
                .filter(lot -> lot.getExpiresAt().isAfter(minimumValidExpiry))
                .filter(lot -> lot.getQuantity() >= requiredQuantity)
                .min(Comparator
                        .comparing(StockLot::getExpiresAt)
                        .thenComparing(lot -> lot.getId().value()))
                .orElseThrow(() -> new LotAllocationPolicyException(
                        "No single eligible stock lot with expiry after " + minimumValidExpiry
                                + " to allocate quantity: " + requiredQuantity
                ));

        return List.of(new LotAllocation(selectedLot.getId(), requiredQuantity));
    }
}
