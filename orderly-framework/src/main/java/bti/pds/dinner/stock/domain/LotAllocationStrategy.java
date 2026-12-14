package bti.pds.dinner.stock.domain;

import java.time.LocalDate;
import java.util.List;

public interface LotAllocationStrategy {
    boolean requiresExpiryDate();
    List<LotAllocation> allocate(List<StockLot> availableLots, int requiredQuantity, LocalDate referenceDate);
}
