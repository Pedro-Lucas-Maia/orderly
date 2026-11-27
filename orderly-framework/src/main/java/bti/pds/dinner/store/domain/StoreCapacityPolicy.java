package bti.pds.dinner.store.domain;

import java.time.LocalTime;
import java.util.Objects;

public abstract class StoreCapacityPolicy {

    public final StoreStatus evaluateAutomaticStatus(
            Store store,
            LocalTime currentTime,
            int currentOrdersInProgress
    ) {
        Objects.requireNonNull(store, "Store is required");
        Objects.requireNonNull(currentTime, "Current time is required");
        if (currentOrdersInProgress < 0) {
            throw new IllegalArgumentException("Current orders in progress cannot be negative");
        }

        if (!store.isOpenAt(currentTime)) {
            return StoreStatus.FECHADA;
        }

        if (!meetsOperationalRequirements(store, currentTime)) {
            return StoreStatus.PAUSADA;
        }

        if (!store.isAutomaticPause()) {
            return StoreStatus.ABERTA;
        }

        int currentWorkload = calculateCurrentWorkload(currentOrdersInProgress);
        int effectiveCapacity = calculateEffectiveCapacity(store, currentTime);

        if (currentWorkload < 0) {
            throw new IllegalStateException("Calculated workload cannot be negative");
        }

        return currentWorkload >= effectiveCapacity ? StoreStatus.PAUSADA : StoreStatus.ABERTA;
    }

    protected boolean meetsOperationalRequirements(Store store, LocalTime currentTime) {
        return true;
    }

    protected abstract int calculateCurrentWorkload(int currentOrdersInProgress);

    protected abstract int calculateEffectiveCapacity(Store store, LocalTime currentTime);
}
