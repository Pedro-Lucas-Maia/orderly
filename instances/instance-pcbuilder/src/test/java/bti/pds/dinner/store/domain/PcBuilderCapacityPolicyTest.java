package bti.pds.dinner.store.domain;

import org.junit.jupiter.api.Test;

import java.time.LocalTime;

import static org.junit.jupiter.api.Assertions.assertEquals;

class PcBuilderCapacityPolicyTest {

    private final PcBuilderCapacityPolicy policy = new PcBuilderCapacityPolicy();

    @Test
    void returnsClosedWhenOutsideOpeningHours() {
        Store store = store(LocalTime.of(9, 0), LocalTime.of(19, 0), 3, true);

        assertEquals(StoreStatus.FECHADA, policy.evaluateAutomaticStatus(store, LocalTime.of(8, 59), 0));
    }

    @Test
    void evaluatesFullShiftManHoursCapacity() {
        Store store = store(LocalTime.of(9, 0), LocalTime.of(19, 0), 3, true);

        assertEquals(StoreStatus.ABERTA, policy.evaluateAutomaticStatus(store, LocalTime.of(14, 0), 5));
        assertEquals(StoreStatus.PAUSADA, policy.evaluateAutomaticStatus(store, LocalTime.of(14, 0), 6));
    }

    @Test
    void halvesEffectiveCapacityDuringLastTwoHoursOfShift() {
        Store store = store(LocalTime.of(9, 0), LocalTime.of(19, 0), 3, true);

        assertEquals(StoreStatus.ABERTA, policy.evaluateAutomaticStatus(store, LocalTime.of(17, 0), 2));
        assertEquals(StoreStatus.PAUSADA, policy.evaluateAutomaticStatus(store, LocalTime.of(17, 0), 3));
    }

    @Test
    void keepsStoreOpenWhenAutomaticPauseIsDisabled() {
        Store store = store(LocalTime.of(9, 0), LocalTime.of(19, 0), 3, false);

        assertEquals(StoreStatus.ABERTA, policy.evaluateAutomaticStatus(store, LocalTime.of(17, 30), 20));
    }

    @Test
    void maintainsFullCapacityAtAllTimesFor24HourStore() {
        Store store = store(LocalTime.of(0, 0), LocalTime.of(0, 0), 2, true);

        assertEquals(StoreStatus.ABERTA, policy.evaluateAutomaticStatus(store, LocalTime.of(23, 30), 3));
        assertEquals(StoreStatus.PAUSADA, policy.evaluateAutomaticStatus(store, LocalTime.of(23, 30), 4));
    }

    private static Store store(LocalTime openingTime, LocalTime closingTime, int benches, boolean automaticPause) {
        return new Store(
                1L,
                "Orderly Custom Rigs",
                openingTime,
                closingTime,
                benches,
                automaticPause,
                StoreStatus.ABERTA,
                "Av. Salgado Filho",
                "3000",
                "Lagoa Nova",
                "Natal",
                "59078-970"
        );
    }
}
