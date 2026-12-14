package bti.pds.dinner.sales.domain;

import org.springframework.stereotype.Component;

@Component
public class PcBuilderSaleConsumptionStrategy implements SaleConsumptionStrategy {

    @Override
    public boolean canBeCancelled(SaleStatus saleStatus) {
        return saleStatus == SaleStatus.PENDENTE || saleStatus == SaleStatus.EM_PREPARO;
    }

    @Override
    public boolean shouldRestoreOnCancellation(SaleStatus saleStatus) {
        return saleStatus == SaleStatus.PENDENTE || saleStatus == SaleStatus.EM_PREPARO;
    }

    @Override
    public double getProductionLossFactor() {
        return 0.0;
    }
}
