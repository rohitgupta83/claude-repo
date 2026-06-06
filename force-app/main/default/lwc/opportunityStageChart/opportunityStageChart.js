import { LightningElement, wire } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import getOpportunitiesByStage from '@salesforce/apex/OpportunityStageChartController.getOpportunitiesByStage';

const CHART_HEIGHT_PX = 180;
const BAR_COLORS = [
    '#0176d3', '#032d60', '#1b5297', '#107cad', '#0d9dda',
    '#4bca81', '#3bba4c', '#ffb75d', '#fe9339', '#ba0517',
    '#706e6b', '#9050e9'
];

export default class OpportunityStageChart extends LightningElement {
    currentView = 'count';
    stageData = [];
    isLoading = true;
    hasError = false;
    errorMessage = '';

    @wire(getOpportunitiesByStage)
    wiredData({ error, data }) {
        this.isLoading = false;
        if (data) {
            this.stageData = data;
        } else if (error) {
            this.hasError = true;
            this.errorMessage =
                error.body && error.body.message
                    ? error.body.message
                    : 'An error occurred while loading opportunity data.';
            this.dispatchEvent(
                new ShowToastEvent({
                    title: 'Error Loading Chart',
                    message: this.errorMessage,
                    variant: 'error'
                })
            );
        }
    }

    get hasData() {
        return !this.isLoading && !this.hasError && this.stageData.length > 0;
    }

    get countVariant() {
        return this.currentView === 'count' ? 'brand' : 'neutral';
    }

    get amountVariant() {
        return this.currentView === 'amount' ? 'brand' : 'neutral';
    }

    get chartData() {
        const isCount = this.currentView === 'count';
        const values = this.stageData.map(s => (isCount ? s.count : s.totalAmount || 0));
        const maxValue = Math.max(...values, 1);

        return this.stageData.map((stage, index) => {
            const value = isCount ? stage.count : stage.totalAmount || 0;
            const heightPx = Math.max(Math.round((value / maxValue) * CHART_HEIGHT_PX), 4);
            const color = BAR_COLORS[index % BAR_COLORS.length];
            const displayValue = isCount
                ? String(stage.count)
                : this.formatCurrency(stage.totalAmount);
            const tooltip = `${stage.stageName}\nCount: ${stage.count}\nAmount: ${this.formatCurrency(stage.totalAmount)}`;

            return {
                stageName: stage.stageName,
                displayValue,
                tooltip,
                ariaLabel: `${stage.stageName}: ${displayValue}`,
                barStyle: `height: ${heightPx}px; background-color: ${color};`
            };
        });
    }

    get totalOpportunities() {
        return this.stageData.reduce((sum, s) => sum + s.count, 0);
    }

    get totalAmountFormatted() {
        const total = this.stageData.reduce((sum, s) => sum + (s.totalAmount || 0), 0);
        return this.formatCurrency(total);
    }

    handleViewToggle(event) {
        this.currentView = event.currentTarget.dataset.value;
    }

    formatCurrency(value) {
        if (value == null) return '$0';
        return new Intl.NumberFormat('en-US', {
            style: 'currency',
            currency: 'USD',
            maximumFractionDigits: 0
        }).format(value);
    }
}
