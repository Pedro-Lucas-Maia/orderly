package bti.pds.dinner.stock.domain;

import bti.pds.dinner.stock.domain.exception.InsufficientStockException;
import org.junit.jupiter.api.Test;

import java.time.LocalDate;
import java.time.LocalDateTime;
import java.util.List;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertThrows;

class PcBuilderLotAllocationStrategyTest {

    private static final LocalDate REFERENCE_DATE = LocalDate.of(2026, 12, 14);

    private final PcBuilderLotAllocationStrategy strategy = new PcBuilderLotAllocationStrategy();

    @Test
    void doesNotRequireExpiryDate() {
        assertFalse(strategy.requiresExpiryDate());
    }

    @Test
    void prioritizesFifoOverFefo() {
        StockLot lotA = lot(1L, 5, REFERENCE_DATE.minusDays(30).atStartOfDay(), REFERENCE_DATE.plusDays(365));
        StockLot lotB = lot(2L, 5, REFERENCE_DATE.minusDays(10).atStartOfDay(), REFERENCE_DATE.plusDays(30));

        List<LotAllocation> allocations = strategy.allocate(List.of(lotB, lotA), 3, REFERENCE_DATE);

        assertEquals(1, allocations.size());
        assertEquals(1L, allocations.getFirst().lotId().value());
        assertEquals(3, allocations.getFirst().quantity());
    }

    @Test
    void splitsConsumptionAcrossMultipleLotsInFifoOrder() {
        StockLot lotA = lot(1L, 2, REFERENCE_DATE.minusDays(60).atStartOfDay(), null);
        StockLot lotB = lot(2L, 5, REFERENCE_DATE.minusDays(20).atStartOfDay(), null);

        List<LotAllocation> allocations = strategy.allocate(List.of(lotB, lotA), 4, REFERENCE_DATE);

        assertEquals(2, allocations.size());
        assertEquals(1L, allocations.get(0).lotId().value());
        assertEquals(2, allocations.get(0).quantity());
        assertEquals(2L, allocations.get(1).lotId().value());
        assertEquals(2, allocations.get(1).quantity());
    }

    @Test
    void breaksTiesDeterministicallyByLotId() {
        LocalDateTime sameReceivedAt = REFERENCE_DATE.minusDays(15).atTime(10, 30);
        StockLot lot20 = lot(20L, 3, sameReceivedAt, null);
        StockLot lot12 = lot(12L, 3, sameReceivedAt, null);

        List<LotAllocation> allocations = strategy.allocate(List.of(lot20, lot12), 2, REFERENCE_DATE);

        assertEquals(1, allocations.size());
        assertEquals(12L, allocations.getFirst().lotId().value());
        assertEquals(2, allocations.getFirst().quantity());
    }

    @Test
    void throwsInsufficientStockWhenTotalBalanceIsBelowRequired() {
        StockLot lotA = lot(1L, 2, REFERENCE_DATE.minusDays(20).atStartOfDay(), null);
        StockLot lotB = lot(2L, 1, REFERENCE_DATE.minusDays(10).atStartOfDay(), null);

        assertThrows(InsufficientStockException.class, () -> strategy.allocate(List.of(lotA, lotB), 4, REFERENCE_DATE));
    }

    @Test
    void throwsInsufficientStockWhenLotsAreEmptyOrNullOrZeroQuantity() {
        StockLot depleted = lot(1L, 0, REFERENCE_DATE.minusDays(10).atStartOfDay(), null);

        assertThrows(InsufficientStockException.class, () -> strategy.allocate(List.of(), 1, REFERENCE_DATE));
        assertThrows(InsufficientStockException.class, () -> strategy.allocate(null, 1, REFERENCE_DATE));
        assertThrows(InsufficientStockException.class, () -> strategy.allocate(List.of(depleted), 1, REFERENCE_DATE));
    }

    @Test
    void throwsIllegalArgumentWhenRequiredQuantityIsNotPositive() {
        StockLot lotA = lot(1L, 5, REFERENCE_DATE.minusDays(10).atStartOfDay(), null);

        assertThrows(IllegalArgumentException.class, () -> strategy.allocate(List.of(lotA), 0, REFERENCE_DATE));
        assertThrows(IllegalArgumentException.class, () -> strategy.allocate(List.of(lotA), -5, REFERENCE_DATE));
    }

    private static StockLot lot(Long id, int quantity, LocalDateTime receivedAt, LocalDate expiresAt) {
        return StockLot.builder()
                .id(new StockLotId(id))
                .stockItemId(new StockItemId(10L))
                .quantity(quantity)
                .expiresAt(expiresAt)
                .receivedAt(receivedAt)
                .build();
    }
}
