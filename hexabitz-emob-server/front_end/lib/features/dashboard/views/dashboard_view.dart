import 'package:emob_front/core/shared_widget/error_widget.dart';
import 'package:emob_front/core/shared_widget/loading_screen.dart';
import 'package:emob_front/core/shared_widget/side_menu.dart';
import 'package:emob_front/core/theme/app_colors.dart';
import 'package:emob_front/features/dashboard/blocs/dashboard_bloc.dart';
import 'package:emob_front/features/dashboard/models/dashborad_model.dart';
import 'package:emob_front/features/dashboard/views/widgets/map_screen_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class DashboardView extends StatefulWidget {
  const DashboardView({super.key});

  @override
  State<DashboardView> createState() => _DashboardViewState();
}

class _DashboardViewState extends State<DashboardView> {
  @override
  Widget build(BuildContext context) {
    return  BlocProvider(
      create: (context) => DashboardBloc()..add(FetchDashboardData()),
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: AppColors.appBarColor,
          title: Text(
            'Dashboard',
            style: Theme.of(context)
                .textTheme
                .displayLarge!
                .apply(color: AppColors.white),
          ),
          centerTitle: true,
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: 15),
              child: InkWell(
                borderRadius: const BorderRadius.all(Radius.circular(25)),
                onTap: () {
               //   showUserProfileOverlay(context);
                },
                child: const Row(
                  children: [
                    Icon(
                      Icons.account_circle,
                      size: 35,
                    ),
                    SizedBox(
                      width: 5,
                    ),
                    Text(
                      "user"/*AppSettings.clientModel!.username.toString()*/,
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        drawer: const SideMenu(),
        body: Builder(
          builder: (context) => BlocBuilder(
            buildWhen: (_, current) => (current as DashboardState).rebuild,
            bloc: BlocProvider.of<DashboardBloc>(context),
            builder: (context, state) {
              if (state is DashboardLoadingState) {
                return const LoadingScreen();
              } else if (state is DashboardSuccessState) {
                return DashboardPage(
                  dashboardModel: state.dashboardModel,
                );
              } else if (state is DashboardFailureState) {
                return SimpleErrorWidget(
                  type: state.error.errorType,
                  body: state.error.msg,
                  canClose: false,
                  tryAgainFunction: () {
                    BlocProvider.of<DashboardBloc>(context)
                        .add(FetchDashboardData());
                  },
                );
              }
              return const SizedBox();
            },
          ),
        ),
      ),
    );
  }
}

class DashboardPage extends StatefulWidget {
  final DashboardModel dashboardModel;
  const DashboardPage({required this.dashboardModel,super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  @override
  Widget build(BuildContext context) {
    return  Column(
      children: [
        Expanded(child: MapScreenView(scooters: widget.dashboardModel.scooters!,)),
        const SizedBox(height: 200,)
      ],
    );
  }
}


