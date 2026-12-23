import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';


import '../../../core/routes/routes.dart';
import '../../../core/services/api/api_urls.dart';
import '../../../core/services/storage_service.dart';
import '../../../core/shared_widget/error_widget.dart';
import '../../../core/shared_widget/image_background_widget.dart';
import '../../../core/shared_widget/loader.dart';
import '../../../core/shared_widget/simple_button.dart';
import '../../../core/shared_widget/simple_text_field.dart';
import '../../../core/theme/app_colors.dart';
import '../blocs/account_bloc.dart';

class SignInPage extends StatefulWidget {
  const SignInPage({Key? key}) : super(key: key);
  @override
  State<SignInPage> createState() => _SignInPageState();
}

class _SignInPageState extends State<SignInPage> {
  TextEditingController userNameController = TextEditingController();
  TextEditingController passwordController = TextEditingController();
  TextEditingController serverIPController = TextEditingController();

  final _formKey = GlobalKey<FormState>();

  @override
  void initState() {
    String url = ApiUrls.BASE_URL.split('/api').first;
    serverIPController.text = url;
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: BlocProvider(
        create: (context) => AccountBloc(),
        child: Builder(
          builder: (context) {
            return BlocListener(
              bloc: BlocProvider.of<AccountBloc>(context),
              listener: (context, state) {
                if (state is AccountLoaded) {
                  Navigator.of(context).pushNamedAndRemoveUntil(
                      AppRoutes.SPLASH_SCREEN_ROUTE,
                      (Route<dynamic> route) => false);
                }
              },
              child: ImageBackground(
                child: Form(
                  key: _formKey,
                  child: Center(
                    child: SizedBox(
                        child: Stack(
                      children: [
                        Center(
                          child: Container(
                            width: 600,
                            decoration: BoxDecoration(
                                color: AppColors.accentColor.withOpacity(0.5)),
                            child: ListView(
                              shrinkWrap: true,
                              padding: const EdgeInsets.all(40),
                              physics: const BouncingScrollPhysics(),
                              children: [
                                const SizedBox(
                                  height: 20,
                                ),
                                Image.asset(
                                  'assets/images/ixora_logo.png',
                                  color:
                                      const Color.fromARGB(255, 240, 255, 250),
                                  height: 80,
                                  width: 140,
                                ),
/*                              Image.asset(
                                  'assets/images/eco_build_logo.png',
                                  height: 80.h,
                                  width: 140.w,
                                ),*/
                                const SizedBox(
                                  height: 10,
                                ),
                                Text("Welcome to BLA BLA \n",
                                    textAlign: TextAlign.center,
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodyLarge!
                                        .apply(
                                            color: AppColors.white,
                                            fontSizeDelta: -1)
                                        .copyWith(
                                            //  fontWeight: FontWeight.bold,
                                            fontSize: 25)),
                                SimpleTextField(
                                  textEditingController: userNameController,
                                  validator:(value){
                                  if(value!.isEmpty){
                                    return'Username is Required';
                                  }
                                  return null;
                                  } ,
                                  isPasswordField: false,
                                  textLabel: 'Username',
                                  onChanged: (value) {
                                    setState(() {});
                                  },
                                  icon: Icon(
                                    Icons.person,
                                    color: AppColors.white,
                                  ),
                                ),
                                SimpleTextField(
                                  textEditingController: passwordController,
                                  isPasswordField: true,
                                  textLabel: 'Password',
                                  validator:(value){
                                    if(value!.isEmpty){
                                      return 'password is required';
                                    }
                                    if(value.length<6){
                                      return 'password must be at least 6 digits long';
                                    }
                                    return null;
                                  },
                                  onChanged: (value) {
                                    setState(() {});
                                  },
                                  icon:
                                      Icon(Icons.lock, color: AppColors.white),
                                ),
                                const SizedBox(
                                  height: 40,
                                ),
                                BlocBuilder(
                                  bloc: BlocProvider.of<AccountBloc>(context),
                                  builder: (context, state) {
                                    if (state is AccountLoading) {
                                      return const LoaderWidget();
                                    } else if (state is AccountLoadError) {
                                      return ListView(
                                        shrinkWrap: true,
                                        children: [
                                          Padding(
                                            padding: const EdgeInsets.symmetric(
                                                vertical: 8),
                                            child: SimpleErrorWidget(
                                              isForLogin: true,
                                              type: state.error.errorType,
                                              body: state.error.msg,
                                              backgroundColor:
                                                  Colors.transparent,
                                              textColor: Colors.redAccent,
                                              withBorder: false,
                                              canClose: false,
                                            ),
                                          ),
                                          Padding(
                                            padding: const EdgeInsets.all(8.0),
                                            child: UnconstrainedBox(
                                              child: SizedBox(
                                                height: 45,
                                                width: 250,
                                                child: SimpleButton(
                                                  onPressed: ((userNameController
                                                              .text
                                                              .isNotEmpty) &&
                                                          (passwordController
                                                              .text.isNotEmpty))
                                                      ? () {
                                                          if (_formKey
                                                              .currentState!
                                                              .validate()) {
                                                            BlocProvider.of<
                                                                        AccountBloc>(
                                                                    context)
                                                                .add(SignIn(
                                                                    userName:
                                                                        userNameController
                                                                            .text,
                                                                    password:
                                                                        passwordController
                                                                            .text));
                                                          } else {}
                                                        }
                                                      : null,
                                                  title: "Login",
                                                ),
                                              ),
                                            ),
                                          )
                                        ],
                                      );
                                    } else {
                                      return Padding(
                                        padding: const EdgeInsets.all(8.0),
                                        child: UnconstrainedBox(
                                          child: SizedBox(
                                            height: 45,
                                            width: 250,
                                            child: SimpleButton(
                                              onPressed: ((userNameController
                                                          .text.isNotEmpty) &&
                                                      (passwordController
                                                          .text.isNotEmpty))
                                                  ? () {
                                                      if (_formKey.currentState!
                                                          .validate()) {
                                                        BlocProvider.of<
                                                                    AccountBloc>(
                                                                context)
                                                            .add(SignIn(
                                                                userName:
                                                                    userNameController
                                                                        .text,
                                                                password:
                                                                    passwordController
                                                                        .text));
                                                      } else {}
                                                    }
                                                  : null,
                                              title: "Login",
                                            ),
                                          ),
                                        ),
                                      );
                                    }
                                  },
                                ),
                                const SizedBox(
                                  height: 40,
                                ),
                              ],
                            ),
                          ),
                        ),
/*                        Align(
                          alignment: Alignment(
                              Responsive.isMobile(context) ? 0.9 : 0.97, 1),
                          child: SizedBox(
                            width: 20,
                            child: IconButton(
                              icon: const Icon(Icons.add),
                              onPressed: () {
                                _showDialog();
                              },
                            ),
                          ),
                        ),
                        Align(
                          alignment: Alignment(
                              Responsive.isMobile(context) ? -0.9 : -0.97, 1),
                          child: Text( serverIPController.text,style: TextStyle(color: AppColors.whiteRalColor),),
                        )*/
                      ],
                    )),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
  _setState(){
    setState(() {

    });
  }

  void _showDialog() {
    showGeneralDialog(
      barrierLabel: "Label",
      barrierDismissible: true,
      barrierColor: Colors.black.withOpacity(0.5),
      transitionDuration: const Duration(milliseconds: 700),
      context: context,
      pageBuilder: (context, anim1, anim2) {
        return Align(
          alignment: Alignment.center,
          child: Container(
            height: 200,
            width: 350,
            margin: const EdgeInsets.only(bottom: 50, left: 12, right: 12),
            decoration: BoxDecoration(
              color: const Color(0xffeceaea),
              borderRadius: BorderRadius.circular(40),
            ),
            // padding: const EdgeInsets.all(30),
            child: SizedBox.expand(child: StatefulBuilder(
              builder: (context, setState) {
                return Flex(
                  direction: Axis.vertical,
                  children: [
                    const SizedBox(
                      height: 30,
                    ),
                    Flexible(
                      flex: 3,
                      fit: FlexFit.loose,
                      child: Material(
                        color: Colors.transparent,
                        child: SizedBox(
                          width: 250,
                          //height: 50,
                          child: SimpleTextField(
                            textEditingController: serverIPController,
                            isPasswordField: false,
                            //validator: requiredValidator,
                            textLabel: 'Server IP',
                            hint: 'https://localhost:5000',
                            // validator: passwordValidator,
                            color: AppColors.appBarColor,
                            onChanged: (value) {
                              _setState();
                              setState(() {});
                            },
                          ),
                        ),
                      ),
                    ),
                    //AbsordPointer
                    Flexible(
                      flex: 2,
                      fit: FlexFit.tight,
                      child: Center(
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: [
                            ElevatedButton(
                              style: ButtonStyle(
                                backgroundColor:
                                    MaterialStateProperty.all(Colors.blue),
                              ),
                              child: const Padding(
                                padding: EdgeInsets.all(8.0),
                                child: Text('Cancel',
                                    style: TextStyle(
                                        color: Colors.white, fontSize: 14)),
                              ),
                              onPressed: () {
                                Navigator.pop(context);
                              },
                            ),
                            ElevatedButton(
                              /*  style: ButtonStyle(
                                backgroundColor: MaterialStateProperty.all(Colors.blue)),*/
                              child: const Padding(
                                padding: EdgeInsets.all(8.0),
                                child: Text('Apply',
                                    style: TextStyle(
                                        color: Colors.white, fontSize: 14)),
                              ),
                              onPressed: () async {
                                if (serverIPController.text.isNotEmpty) {
                                  ApiUrls.URL = serverIPController.text;
                                  await StorageService()
                                      .write("URL", serverIPController.text);
                                  ApiUrls.BASE_URL = '${ApiUrls.URL}/api/';
                                  ApiUrls.BASE_URL_SIGNALR =
                                      '${ApiUrls.URL}/readsHub';
                                }
                                if (mounted) {
                                  Navigator.pop(context);
                                }
                              },
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                );
              },
            )),
          ),
        );
      },
      transitionBuilder: (context, anim1, anim2, child) {
        return SlideTransition(
          position: Tween(begin: const Offset(0, -1), end: const Offset(0, 0))
              .animate(anim1),
          child: child,
        );
      },
    );
  }
}
