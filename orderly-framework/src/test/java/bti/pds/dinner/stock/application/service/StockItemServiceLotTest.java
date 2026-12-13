package bti.pds.dinner.stock.application.service;

import bti.pds.dinner.common.domain.PageQuery;
import bti.pds.dinner.common.domain.PagedResult;
import bti.pds.dinner.stock.application.input.RegisterMovementInput;
import bti.pds.dinner.stock.application.output.StockItemOutput;
import bti.pds.dinner.stock.application.output.StockLotOutput;
import bti.pds.dinner.stock.domain.LotAllocation;
import bti.pds.dinner.stock.domain.LotAllocationStrategy;
import bti.pds.dinner.stock.domain.MovementType;
import bti.pds.dinner.stock.domain.ProductCompositionRepository;
import bti.pds.dinner.stock.domain.Stock;
import bti.pds.dinner.stock.domain.StockId;
import bti.pds.dinner.stock.domain.StockItem;
import bti.pds.dinner.stock.domain.StockItemFilter;
import bti.pds.dinner.stock.domain.StockItemId;
import bti.pds.dinner.stock.domain.StockItemRepository;
import bti.pds.dinner.stock.domain.StockLot;
import bti.pds.dinner.stock.domain.StockLotId;
import bti.pds.dinner.stock.domain.StockLotRepository;
import bti.pds.dinner.stock.domain.StockMovement;
import bti.pds.dinner.stock.domain.StockMovementId;
import bti.pds.dinner.stock.domain.StockMovementRepository;
import bti.pds.dinner.stock.domain.StockRepository;
import bti.pds.dinner.stock.domain.exception.InsufficientStockException;
import bti.pds.dinner.stock.domain.exception.MissingLotExpiryException;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;

import java.math.BigDecimal;
import java.time.Clock;
import java.time.Instant;
import java.time.LocalDate;
import java.time.ZoneOffset;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.Optional;
import java.util.concurrent.atomic.AtomicLong;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertNull;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.junit.jupiter.api.Assertions.assertTrue;

class StockItemServiceLotTest {

    private static final Clock CLOCK = Clock.fixed(Instant.parse("2026-03-31T12:00:00Z"), ZoneOffset.UTC);

    private FakeStockItemRepository items;
    private FakeStockLotRepository lots;
    private FakeStockMovementRepository movements;
    private FakeLotAllocationStrategy allocationStrategy;
    private StockItemService service;

    @BeforeEach
    void setUp() {
        items = new FakeStockItemRepository();
        lots = new FakeStockLotRepository();
        movements = new FakeStockMovementRepository();
        allocationStrategy = new FakeLotAllocationStrategy();
        service = new StockItemService(
                new FakeStockRepository(),
                items,
                movements,
                lots,
                new FakeProductCompositionRepository(),
                allocationStrategy,
                CLOCK,
                365,
                90
        );
    }

    @Test
    void deductsFromTheLotSelectedByStrategy() {
        items.save(item(1L, 15));
        lots.save(lot(1L, 1L, 10, LocalDate.of(2026, 4, 1)));
        lots.save(lot(2L, 1L, 5, LocalDate.of(2026, 5, 1)));

        service.deductStock(1L, 8, "Order #1", null);

        assertEquals(7, items.findById(new StockItemId(1L)).orElseThrow().getCurrentQuantity());
        List<StockLot> remaining = lots.findByStockItemId(new StockItemId(1L));
        assertEquals(2, remaining.size());
        StockLot firstLot = remaining.stream().filter(lot -> lot.getId().value() == 1L).findFirst().orElseThrow();
        StockLot secondLot = remaining.stream().filter(lot -> lot.getId().value() == 2L).findFirst().orElseThrow();
        assertEquals(2, firstLot.getQuantity());
        assertEquals(5, secondLot.getQuantity());
    }

    @Test
    void splitsDeductionAcrossLotsAndKeepsQuantityInSync() {
        items.save(item(1L, 60));
        lots.save(lot(1L, 1L, 10, LocalDate.of(2026, 4, 1)));
        lots.save(lot(2L, 1L, 50, LocalDate.of(2026, 5, 1)));

        service.deductStock(1L, 30, "Order #2", null);

        assertEquals(30, items.findById(new StockItemId(1L)).orElseThrow().getCurrentQuantity());
        List<StockLot> remaining = lots.findByStockItemId(new StockItemId(1L));
        assertEquals(1, remaining.size());
        assertEquals(2L, remaining.getFirst().getId().value());
        assertEquals(30, remaining.getFirst().getQuantity());
        assertEquals(2, movements.saved.size());
        int lotSum = remaining.stream().mapToInt(StockLot::getQuantity).sum();
        assertEquals(items.findById(new StockItemId(1L)).orElseThrow().getCurrentQuantity(), lotSum);
    }

    @Test
    void doesNotChangeLotsWhenAllocationFails() {
        items.save(item(1L, 4));
        lots.save(lot(1L, 1L, 4, LocalDate.of(2026, 4, 1)));

        assertThrows(InsufficientStockException.class, () -> service.deductStock(1L, 5, "Order #3", null));

        assertEquals(4, items.findById(new StockItemId(1L)).orElseThrow().getCurrentQuantity());
        assertEquals(4, lots.findByStockItemId(new StockItemId(1L)).getFirst().getQuantity());
        assertTrue(movements.saved.isEmpty());
    }

    @Test
    void entradaRequiresExpiryDate() {
        items.save(item(1L, 0));

        assertThrows(MissingLotExpiryException.class, () -> service.registerMovement(
                1L,
                new RegisterMovementInput(MovementType.ENTRADA, 10, "Restock", null)
        ));
    }

    @Test
    void entradaCreatesLotAndIncreasesBalance() {
        items.save(item(1L, 0));

        StockItemOutput output = service.registerMovement(
                1L,
                new RegisterMovementInput(MovementType.ENTRADA, 10, "Restock", LocalDate.of(2026, 6, 1))
        );

        assertEquals(10, output.currentQuantity());
        List<StockLotOutput> listed = service.listLots(1L);
        assertEquals(1, listed.size());
        assertEquals(10, listed.getFirst().quantity());
        assertEquals(LocalDate.of(2026, 6, 1), listed.getFirst().expiresAt());
    }

    @Test
    void fullyConsumedLotIsKeptButHiddenFromListing() {
        items.save(item(1L, 10));
        lots.save(lot(1L, 1L, 10, LocalDate.of(2026, 4, 1)));

        service.deductStock(1L, 10, "Order #4", "sale-4");

        StockLot kept = lots.findById(new StockLotId(1L)).orElseThrow();
        assertEquals(0, kept.getQuantity());
        assertTrue(service.listLots(1L).isEmpty());
    }

    @Test
    void restoreByReferenceReturnsQuantityToOriginalLots() {
        items.save(item(1L, 15));
        LocalDate expiryA = LocalDate.of(2026, 4, 1);
        LocalDate expiryB = LocalDate.of(2026, 5, 1);
        lots.save(lot(1L, 1L, 10, expiryA));
        lots.save(lot(2L, 1L, 5, expiryB));

        service.deductStock(1L, 12, "Order #5", "sale-1");
        assertEquals(3, items.findById(new StockItemId(1L)).orElseThrow().getCurrentQuantity());
        assertEquals(0, lots.findById(new StockLotId(1L)).orElseThrow().getQuantity());

        service.restoreStockByReference("sale-1", "Cancel sale-1");

        assertEquals(15, items.findById(new StockItemId(1L)).orElseThrow().getCurrentQuantity());
        StockLot first = lots.findById(new StockLotId(1L)).orElseThrow();
        StockLot second = lots.findById(new StockLotId(2L)).orElseThrow();
        assertEquals(10, first.getQuantity());
        assertEquals(5, second.getQuantity());
        assertEquals(expiryA, first.getExpiresAt());
        assertEquals(expiryB, second.getExpiresAt());
        assertEquals(LocalDate.of(2026, 3, 1).atStartOfDay(), first.getReceivedAt());
    }

    @Test
    void restoreByReferenceCannotBeRepeatedOrUsedWithUnknownReference() {
        items.save(item(1L, 10));
        lots.save(lot(1L, 1L, 10, LocalDate.of(2026, 4, 1)));
        service.deductStock(1L, 4, "Order #6", "sale-1");
        service.restoreStockByReference("sale-1", "Cancel");

        assertThrows(IllegalStateException.class, () -> service.restoreStockByReference("sale-1", "Cancel again"));
        assertThrows(IllegalStateException.class, () -> service.restoreStockByReference("unknown", "Cancel"));
    }

    @Test
    void entradaWithoutExpiryIsAcceptedWhenStrategyDoesNotRequireIt() {
        allocationStrategy.requiresExpiry = false;
        items.save(item(1L, 0));

        service.registerMovement(1L, new RegisterMovementInput(MovementType.ENTRADA, 3, "Restock", null));

        List<StockLotOutput> listed = service.listLots(1L);
        assertEquals(1, listed.size());
        assertNull(listed.getFirst().expiresAt());
        assertNull(listed.getFirst().daysUntilExpiry());
    }

    @Test
    void entradaWithoutExpiryFailsWhenStrategyRequiresIt() {
        allocationStrategy.requiresExpiry = true;
        items.save(item(1L, 0));

        assertThrows(MissingLotExpiryException.class, () -> service.registerMovement(
                1L, new RegisterMovementInput(MovementType.ENTRADA, 3, "Restock", null)));
    }

    private static StockItem item(Long id, int quantity) {
        return StockItem.builder()
                .id(new StockItemId(id))
                .stockId(new StockId(1L))
                .name("Component A")
                .category("Raw Material")
                .unit("UNIT")
                .currentQuantity(quantity)
                .minimumStock(0)
                .unitCost(new BigDecimal("1.00"))
                .active(true)
                .deletedAt(null)
                .build();
    }

    private static StockLot lot(Long id, Long itemId, int quantity, LocalDate expiresAt) {
        return StockLot.builder()
                .id(new StockLotId(id))
                .stockItemId(new StockItemId(itemId))
                .quantity(quantity)
                .expiresAt(expiresAt)
                .receivedAt(LocalDate.of(2026, 3, 1).atStartOfDay())
                .build();
    }

    private static final class FakeLotAllocationStrategy implements LotAllocationStrategy {
        private boolean requiresExpiry = true;

        @Override
        public boolean requiresExpiryDate() {
            return requiresExpiry;
        }

        @Override
        public List<LotAllocation> allocate(List<StockLot> availableLots, int requiredQuantity, LocalDate referenceDate) {
            int remaining = requiredQuantity;
            List<LotAllocation> allocations = new ArrayList<>();
            for (StockLot lot : availableLots) {
                if (remaining == 0) {
                    break;
                }
                int take = Math.min(lot.getQuantity(), remaining);
                allocations.add(new LotAllocation(lot.getId(), take));
                remaining -= take;
            }
            if (remaining > 0) {
                throw new InsufficientStockException("Insufficient stock lots to allocate quantity: " + requiredQuantity);
            }
            return allocations;
        }
    }

    private static final class FakeStockRepository implements StockRepository {
        @Override
        public Stock save(Stock stock) {
            throw new UnsupportedOperationException();
        }

        @Override
        public Optional<Stock> findById(StockId id) {
            return Optional.of(new Stock(id, "Principal"));
        }

        @Override
        public List<Stock> findAll() {
            return List.of();
        }

        @Override
        public void delete(Stock stock) {
        }
    }

    private static final class FakeStockItemRepository implements StockItemRepository {
        private final Map<Long, StockItem> store = new HashMap<>();

        @Override
        public StockItem save(StockItem stockItem) {
            store.put(stockItem.getId().value(), stockItem);
            return stockItem;
        }

        @Override
        public Optional<StockItem> findById(StockItemId id) {
            return Optional.ofNullable(store.get(id.value()));
        }

        @Override
        public Optional<StockItem> findByIdForUpdate(StockItemId id) {
            return findById(id);
        }

        @Override
        public PagedResult<StockItem> findByStockId(StockId stockId, StockItemFilter filter, PageQuery pageQuery) {
            List<StockItem> list = List.copyOf(store.values());
            return new PagedResult<>(list, pageQuery.page(), pageQuery.size(), list.size(), 1, true, true);
        }

        @Override
        public List<StockItem> findAll(Boolean active) {
            return List.copyOf(store.values());
        }

        @Override
        public void delete(StockItem stockItem) {
            store.remove(stockItem.getId().value());
        }
    }

    private static final class FakeStockLotRepository implements StockLotRepository {
        private final Map<Long, StockLot> store = new HashMap<>();
        private final AtomicLong sequence = new AtomicLong(100);

        @Override
        public StockLot save(StockLot stockLot) {
            StockLot persisted = stockLot.getId() == null
                    ? StockLot.builder()
                    .id(new StockLotId(sequence.incrementAndGet()))
                    .stockItemId(stockLot.getStockItemId())
                    .quantity(stockLot.getQuantity())
                    .expiresAt(stockLot.getExpiresAt())
                    .receivedAt(stockLot.getReceivedAt())
                    .build()
                    : stockLot;
            store.put(persisted.getId().value(), persisted);
            return persisted;
        }

        @Override
        public Optional<StockLot> findById(StockLotId id) {
            return Optional.ofNullable(store.get(id.value()));
        }

        @Override
        public Optional<StockLot> findByIdForUpdate(StockLotId id) {
            return findById(id);
        }

        @Override
        public List<StockLot> findByStockItemIdForUpdate(StockItemId stockItemId) {
            return findByStockItemId(stockItemId);
        }

        @Override
        public List<StockLot> findByStockItemId(StockItemId stockItemId) {
            return store.values().stream()
                    .filter(lot -> lot.getStockItemId().value().equals(stockItemId.value()))
                    .filter(lot -> lot.getQuantity() > 0)
                    .sorted(java.util.Comparator.comparing(StockLot::getExpiresAt,
                            java.util.Comparator.nullsLast(java.util.Comparator.naturalOrder()))
                            .thenComparing(lot -> lot.getId().value()))
                    .toList();
        }

        @Override
        public List<StockLot> findAll() {
            return List.copyOf(store.values());
        }
    }

    private static final class FakeStockMovementRepository implements StockMovementRepository {
        private final List<StockMovement> saved = new ArrayList<>();

        @Override
        public StockMovement save(StockMovement stockMovement) {
            saved.add(stockMovement);
            return stockMovement;
        }

        @Override
        public Optional<StockMovement> findById(StockMovementId id) {
            return Optional.empty();
        }

        @Override
        public List<StockMovement> findByStockItemId(StockItemId stockItemId) {
            return List.copyOf(saved);
        }

        @Override
        public List<StockMovement> findAll() {
            return List.copyOf(saved);
        }

        @Override
        public List<StockMovement> findByReferenceIdAndType(String referenceId, MovementType type) {
            return saved.stream()
                    .filter(m -> referenceId.equals(m.getReferenceId()) && m.getType() == type)
                    .toList();
        }

        @Override
        public boolean existsByReferenceIdAndType(String referenceId, MovementType type) {
            return !findByReferenceIdAndType(referenceId, type).isEmpty();
        }
    }

    private static final class FakeProductCompositionRepository implements ProductCompositionRepository {
        @Override
        public void deleteByStockItemId(StockItemId stockItemId) {
        }
    }
}
