part of 'audit_log_screen.dart';

extension _AuditLogScreenBuild on _AuditLogScreenState {
  Widget _buildPage(BuildContext context) {
    final shop = localizedShopName(
      context,
      ref.watch(shopNameProvider).asData?.value ?? defaultShopName,
    );
    final users = ref.watch(auditLogUsersProvider);
    final groups = _groupEntries(_entries);
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        toolbarHeight: 72,
        leading: IconButton(
          tooltip: appText(context).printerBack,
          icon: const Icon(Icons.arrow_back_outlined),
          onPressed: () => context.pop(),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              appText(context).auditTitle,
              style: PosStyle.rowTitle.copyWith(color: PosStyle.white),
            ),
            Text(
              shop,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: PosStyle.subtitle.copyWith(color: PosStyle.white),
            ),
          ],
        ),
      ),
      body: SafeArea(
        top: false,
        child: RefreshIndicator(
          onRefresh: _reload,
          child: CustomScrollView(
            key: const ValueKey('audit-log-scroll'),
            controller: _scrollController,
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                  PosStyle.inset,
                  PosStyle.inset,
                  PosStyle.inset,
                  0,
                ),
                sliver: SliverToBoxAdapter(
                  child: _AuditFilters(
                    searchController: _searchController,
                    dateLabel: _dateChipLabel,
                    userLabel: _userChipLabel(users),
                    actionLabel: _action == null
                        ? null
                        : auditActionTitle(context, _action!),
                    dateActive: _start != null,
                    userActive: _userId != null,
                    actionActive: _action != null,
                    hasActiveFilters: _hasActiveFilters,
                    resultCount: _resultCount,
                    onSearchChanged: _searchChanged,
                    onPickDate: _openDateFilter,
                    onPickUser: _openUserFilter,
                    onPickAction: _openActionFilter,
                    onClear: _clearFilters,
                  ),
                ),
              ),
              if (_loading)
                const SliverPadding(
                  padding: EdgeInsets.all(PosStyle.inset),
                  sliver: SliverToBoxAdapter(child: PosSkeleton()),
                )
              else if (_loadError != null)
                SliverPadding(
                  padding: const EdgeInsets.all(PosStyle.inset),
                  sliver: SliverToBoxAdapter(
                    child: PosState(
                      appText(context).auditLoadFailed,
                      Icons.error_outline,
                      onRetry: _reload,
                    ),
                  ),
                )
              else if (_entries.isEmpty)
                SliverPadding(
                  padding: const EdgeInsets.all(PosStyle.inset),
                  sliver: SliverToBoxAdapter(
                    child: _AuditEmptyState(
                      message: _hasActiveFilters
                          ? appText(context).auditNoResults
                          : appText(context).auditNoActivity,
                      onClear: _hasActiveFilters ? _clearFilters : null,
                    ),
                  ),
                )
              else ...[
                for (final group in groups) ...[
                  SliverPersistentHeader(
                    pinned: true,
                    delegate: _AuditDayHeaderDelegate(
                      label: _dayLabel(group.date),
                    ),
                  ),
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(
                      PosStyle.inset,
                      0,
                      PosStyle.inset,
                      PosStyle.gap,
                    ),
                    sliver: SliverToBoxAdapter(
                      child: _AuditDayCard(
                        entries: group.entries,
                        onTap: _showEntryDetails,
                      ),
                    ),
                  ),
                ],
                if (_hasMore)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(
                        PosStyle.inset,
                        0,
                        PosStyle.inset,
                        PosStyle.gap,
                      ),
                      child: Center(
                        child: OutlinedButton.icon(
                          onPressed: _loadingMore ? null : _loadMore,
                          icon: _loadingMore
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.expand_more),
                          label: Text(
                            _loadingMore
                                ? appText(context).auditLoadingEntries
                                : appText(context).auditLoadMore,
                          ),
                        ),
                      ),
                    ),
                  ),
                SliverToBoxAdapter(
                  child: SizedBox(
                    height:
                        PosStyle.roomy +
                        MediaQuery.viewPaddingOf(context).bottom,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
