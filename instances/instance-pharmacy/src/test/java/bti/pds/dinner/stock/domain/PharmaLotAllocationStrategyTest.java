package bti.pds.dinner.stock.domain;

import bti.pds.dinner.stock.domain.exception.InsufficientStockException;
import bti.pds.dinner.stock.domain.exception.LotAllocationPolicyException;
import org.junit.jupiter.api.Test;

import java.time.LocalDate;
import java.time.LocalDateTime;
import java.util.List;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.junit.jupiter.api.Assertions.assertTrue;

class PharmaLotAllocationStrategyTest {

    private static final LocalDate TODAY = LocalDate.of(2026, 3, 1);

    private final PharmaLotAllocationStrategy strategy = new PharmaLotAllocationStrategy();

    @Test
    void requiresExpiryDateForPharmaceuticalLots() {
        assertTrue(strategy.requiresExpiryDate());
    }

    @Test
    void allocatesEarliestEligibleLotFollowingFefo() {
        StockLot sooner = lot(1L, 20, TODAY.plusDays(45));
        StockLot later = lot(2L, 50, TODAY.plusDays(90));

        List<LotAllocation> allocations = strategy.allocate(List.of(later, sooner), 15, TODAY);

        assertEquals(1, allocations.size());
        assertEquals(1L, allocations.getFirst().lotId().value());
        assertEquals(15, allocations.getFirst().quantity());
    }

    @Test
    void usesLotIdAsTieBreakerWhenExpiryMatches() {
        LocalDate sameExpiry = TODAY.plusDays(60);
        StockLot first = lot(1L, 15, sameExpiry);
        StockLot second = lot(2L, 15, sameExpiry);

        List<LotAllocation> allocations = strategy.allocate(List.of(second, first), 10, TODAY);

        assertEquals(1, allocations.size());
        assertEquals(1L, allocations.getFirst().lotId().value());
        assertEquals(10, allocations.getFirst().quantity());
    }

    @Test
    void skipsLotsExpiringWithinOrAtTreatmentMargin() {
        StockLot expiresIn15Days = lot(1L, 50, TODAY.plusDays(15));
        StockLot expiresAtBoundary30Days = lot(2L, 50, TODAY.plusDays(30));
        StockLot validLot = lot(3L, 50, TODAY.plusDays(31));

        List<LotAllocation> allocations = strategy.allocate(
                List.of(expiresIn15Days, expiresAtBoundary30Days, validLot),
                20,
                TODAY
        );

        assertEquals(1, allocations.size());
        assertEquals(3L, allocations.getFirst().lotId().value());
        assertEquals(20, allocations.getFirst().quantity());
    }

    @Test
    void throwsPolicyExceptionWhenAllLotsExpireWithinTreatmentMargin() {
        StockLot lot1 = lot(1L, 50, TODAY.plusDays(15));
        StockLot lot2 = lot(2L, 50, TODAY.plusDays(30));

        assertThrows(LotAllocationPolicyException.class, () -> strategy.allocate(List.of(lot1, lot2), 10, TODAY));
    }

    @Test
    void throwsPolicyExceptionWhenQuantityRequiresSplittingAcrossMultipleLots() {
        StockLot lot1 = lot(1L, 10, TODAY.plusDays(45));
        StockLot lot2 = lot(2L, 10, TODAY.plusDays(60));

        assertThrows(LotAllocationPolicyException.class, () -> strategy.allocate(List.of(lot1, lot2), 15, TODAY));
    }

    @Test
    void throwsInsufficientStockWhenTotalQuantityAcrossLotsIsInsufficient() {
        StockLot lot1 = lot(1L, 5, TODAY.plusDays(45));
        StockLot lot2 = lot(2L, 4, TODAY.plusDays(60));

        assertThrows(InsufficientStockException.class, () -> strategy.allocate(List.of(lot1, lot2), 10, TODAY));
    }

    @Test
    void throwsWhenQuantityIsNotPositive() {
        StockLot lot = lot(1L, 10, TODAY.plusDays(45));

        assertThrows(IllegalArgumentException.class, () -> strategy.allocate(List.of(lot), 0, TODAY));
    }

    @Test
    void respectsConfiguredTreatmentMarginDays() {
        PharmaLotAllocationStrategy customStrategy = new PharmaLotAllocationStrategy(10);
        StockLot lotIn11Days = lot(1L, 20, TODAY.plusDays(11));

        List<LotAllocation> allocations = customStrategy.allocate(List.of(lotIn11Days), 5, TODAY);

        assertEquals(1, allocations.size());
        assertEquals(1L, allocations.getFirst().lotId().value());
    }

    private static StockLot lot(Long id, int quantity, LocalDate expiresAt) {
        return StockLot.builder()
                .id(new StockLotId(id))
                .stockItemId(new StockItemId(10L))
                .quantity(quantity)
                .expiresAt(expiresAt)
                .receivedAt(LocalDateTime.of(2026, 2, 1, 10, 0))
                .build();
    }
}
