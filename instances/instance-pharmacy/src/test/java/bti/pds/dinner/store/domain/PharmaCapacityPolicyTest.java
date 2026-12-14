package bti.pds.dinner.store.domain;

import org.junit.jupiter.api.Test;

import java.time.LocalTime;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;

class PharmaCapacityPolicyTest {

    private static final LocalTime VALID_TIME = LocalTime.of(10, 0);
    private static final LocalTime SANITIZATION_TIME = LocalTime.of(12, 30);
    private static final LocalTime AFTER_PHARMACIST_SHIFT = LocalTime.of(20, 30);
    private static final LocalTime CLOSED_TIME = LocalTime.of(7, 0);

    private final PharmaCapacityPolicy policy = new PharmaCapacityPolicy();

    @Test
    void throwsException_whenStoreIsNull() {
        assertThrows(NullPointerException.class, () -> policy.evaluateAutomaticStatus(null, VALID_TIME, 0));
    }

    @Test
    void throwsException_whenCurrentTimeIsNull() {
        Store store = store(true, 10);

        assertThrows(NullPointerException.class, () -> policy.evaluateAutomaticStatus(store, null, 0));
    }

    @Test
    void throwsException_whenCurrentOrdersInProgressIsNegative() {
        Store store = store(true, 10);

        assertThrows(IllegalArgumentException.class, () -> policy.evaluateAutomaticStatus(store, VALID_TIME, -1));
    }

    @Test
    void returnsClosed_whenCurrentTimeIsOutsideOpeningHours() {
        Store store = store(true, 10);

        assertEquals(StoreStatus.FECHADA, policy.evaluateAutomaticStatus(store, CLOSED_TIME, 0));
    }

    @Test
    void returnsPaused_whenInsideSanitizationWindow() {
        Store store = store(false, 10);

        assertEquals(StoreStatus.PAUSADA, policy.evaluateAutomaticStatus(store, SANITIZATION_TIME, 0));
    }

    @Test
    void returnsPaused_whenOutsidePharmacistRtShift() {
        Store store = store(false, 10);

        assertEquals(StoreStatus.PAUSADA, policy.evaluateAutomaticStatus(store, AFTER_PHARMACIST_SHIFT, 0));
    }

    @Test
    void returnsOpen_whenOrdersInProgressBelowSanitaryEffectiveCapacity() {
        // Max = 10 -> capacidade efetiva = 8 (80%)
        Store store = store(true, 10);

        assertEquals(StoreStatus.ABERTA, policy.evaluateAutomaticStatus(store, VALID_TIME, 7));
    }

    @Test
    void returnsPaused_whenOrdersInProgressReachesSanitaryEffectiveCapacity() {
        // Max = 10 -> capacidade efetiva = 8 (80%)
        Store store = store(true, 10);

        assertEquals(StoreStatus.PAUSADA, policy.evaluateAutomaticStatus(store, VALID_TIME, 8));
    }

    @Test
    void returnsOpen_whenAutomaticPauseDisabledAndOperationalRequirementsMet() {
        Store store = store(false, 10);

        assertEquals(StoreStatus.ABERTA, policy.evaluateAutomaticStatus(store, VALID_TIME, 12));
    }

    @Test
    void guaranteesMinimumEffectiveCapacityOfOne_whenMaxOrdersIsOne() {
        Store store = store(true, 1);

        assertEquals(StoreStatus.ABERTA, policy.evaluateAutomaticStatus(store, VALID_TIME, 0));
        assertEquals(StoreStatus.PAUSADA, policy.evaluateAutomaticStatus(store, VALID_TIME, 1));
    }

    @Test
    void respectsConfiguredScheduleAndSafetyMargin() {
        PharmaCapacityPolicy customPolicy = new PharmaCapacityPolicy("09:00", "18:00", "14:00", "15:00", 0.50);
        Store store = store(true, 10);

        assertEquals(StoreStatus.PAUSADA, customPolicy.evaluateAutomaticStatus(store, LocalTime.of(8, 30), 0));
        assertEquals(StoreStatus.PAUSADA, customPolicy.evaluateAutomaticStatus(store, LocalTime.of(14, 30), 0));
        assertEquals(StoreStatus.ABERTA, customPolicy.evaluateAutomaticStatus(store, LocalTime.of(12, 30), 4));
        assertEquals(StoreStatus.PAUSADA, customPolicy.evaluateAutomaticStatus(store, LocalTime.of(12, 30), 5));
    }

    private Store store(boolean automaticPause, int maxOrdersInProgress) {
        return new Store(
                1L,
                "Orderly Pharma",
                LocalTime.of(8, 0),
                LocalTime.of(22, 0),
                maxOrdersInProgress,
                automaticPause,
                StoreStatus.ABERTA,
                "Rua das Flores",
                "100",
                "Centro",
                "Natal",
                "59000-000"
        );
    }
}
