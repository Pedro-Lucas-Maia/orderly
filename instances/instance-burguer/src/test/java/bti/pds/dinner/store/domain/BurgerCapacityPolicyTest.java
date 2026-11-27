package bti.pds.dinner.store.domain;

import org.junit.jupiter.api.Test;

import java.time.LocalTime;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;

class BurgerCapacityPolicyTest {

    private static final LocalTime OPEN_TIME = LocalTime.of(19, 30);
    private static final LocalTime CLOSED_TIME = LocalTime.of(15, 0);

    private final BurgerCapacityPolicy policy = new BurgerCapacityPolicy();

    @Test
    void throwsException_whenStoreIsNull() {
        assertThrows(NullPointerException.class, () -> policy.evaluateAutomaticStatus(null, OPEN_TIME, 0));
    }

    @Test
    void throwsException_whenCurrentTimeIsNull() {
        Store store = store(true, 5);

        assertThrows(NullPointerException.class, () -> policy.evaluateAutomaticStatus(store, null, 0));
    }

    @Test
    void throwsException_whenCurrentOrdersInProgressIsNegative() {
        Store store = store(true, 5);

        assertThrows(IllegalArgumentException.class, () -> policy.evaluateAutomaticStatus(store, OPEN_TIME, -1));
    }

    @Test
    void returnsClosed_whenCurrentTimeIsOutsideOpeningHours() {
        Store store = store(true, 5);

        assertEquals(StoreStatus.FECHADA, policy.evaluateAutomaticStatus(store, CLOSED_TIME, 0));
    }

    @Test
    void returnsOpen_whenOrdersInProgressBelowLimit() {
        Store store = store(true, 5);

        assertEquals(StoreStatus.ABERTA, policy.evaluateAutomaticStatus(store, OPEN_TIME, 4));
    }

    @Test
    void returnsPaused_whenOrdersInProgressReachesLimitAndAutomaticPauseEnabled() {
        Store store = store(true, 5);

        assertEquals(StoreStatus.PAUSADA, policy.evaluateAutomaticStatus(store, OPEN_TIME, 5));
    }

    @Test
    void returnsPaused_whenOrdersInProgressExceedsLimitAndAutomaticPauseEnabled() {
        Store store = store(true, 5);

        assertEquals(StoreStatus.PAUSADA, policy.evaluateAutomaticStatus(store, OPEN_TIME, 6));
    }

    @Test
    void returnsOpen_whenAutomaticPauseDisabledEvenIfExceedingLimit() {
        Store store = store(false, 5);

        assertEquals(StoreStatus.ABERTA, policy.evaluateAutomaticStatus(store, OPEN_TIME, 10));
    }

    private Store store(boolean automaticPause, int maxOrdersInProgress) {
        return new Store(
                1L,
                "Burger Place",
                LocalTime.of(18, 0),
                LocalTime.of(23, 0),
                maxOrdersInProgress,
                automaticPause,
                StoreStatus.ABERTA,
                "Street",
                "10",
                "Downtown",
                "Natal",
                "59000-000"
        );
    }
}
